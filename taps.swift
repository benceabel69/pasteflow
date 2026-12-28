// Which keys reach an event tap, by when it was made: for an app that gets its permission while it runs.
import AppKit
let path = "/tmp/taps.txt"
if !FileManager.default.fileExists(atPath: path) { FileManager.default.createFile(atPath: path, contents: nil) }
let file = FileHandle(forWritingAtPath: path)!
file.seekToEndOfFile()
let start = Date()
func write(_ text: String) { file.write(Data((String(format: "%6.2f  ", Date().timeIntervalSince(start)) + text + "\n").utf8)) }
final class Tap {
    let name: String
    var keys = 0, modifiers = 0
    init(_ name: String) { self.name = name }
}
var taps: [Tap] = []
let kinds: [CGEventType] = [.keyDown, .keyUp, .flagsChanged, .leftMouseDown, .rightMouseDown, .otherMouseDown]
let mask = kinds.reduce(CGEventMask(0)) { $0 | (1 << CGEventMask($1.rawValue)) }
/// What macOS keeps in its own list about the taps of this process.
func kept() -> String {
    var count: UInt32 = 0
    guard CGGetEventTapList(0, nil, &count) == .success, count > 0 else { return "no list" }
    var list = [CGEventTapInformation](repeating: CGEventTapInformation(), count: Int(count))
    guard CGGetEventTapList(count, &list, &count) == .success else { return "no list" }
    return list.prefix(Int(count)).filter { $0.tappingProcess == getpid() }
        .map { String($0.eventsOfInterest, radix: 16) + ($0.enabled ? "" : " (off)") }.joined(separator: " ")
}
func make(_ name: String) {
    let tap = Tap(name)
    let state = "trusted=\(AXIsProcessTrusted()) listen=\(CGPreflightListenEventAccess()) post=\(CGPreflightPostEventAccess())"
    guard let port = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap, eventsOfInterest: mask,
                                       callback: { _, type, event, info in
                                           let tap = Unmanaged<Tap>.fromOpaque(info!).takeUnretainedValue()
                                           if type == .keyDown { tap.keys += 1 } else if type == .flagsChanged { tap.modifiers += 1 }
                                           return Unmanaged.passUnretained(event)
                                       }, userInfo: Unmanaged.passRetained(tap).toOpaque()) else { write("\(name): no tap, \(state)"); return }
    CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, port, 0), .commonModes)
    CGEvent.tapEnable(tap: port, enable: true)
    taps.append(tap)
    write("\(name): made, \(state), macOS keeps \(kept())")
}
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
write("started, asks for \(String(mask, radix: 16)), trusted=\(AXIsProcessTrusted())")
var isTold = false
Timer.scheduledTimer(withTimeInterval: 0.02, repeats: true) { timer in
    guard AXIsProcessTrusted() else { return }
    timer.invalidate()
    make("at once")
    for delay in [0.1, 0.3, 0.6, 1, 2, 4] {
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { make("after \(delay) s") }
    }
    DispatchQueue.main.asyncAfter(deadline: .now() + 8) {
        for tap in taps { write("\(tap.name): heard \(tap.keys) keys and \(tap.modifiers) modifiers") }
        write("at the end macOS keeps \(kept())")
        exit(0)
    }
}
app.run()
