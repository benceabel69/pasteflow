// An app without any permission: what does it hear of the keyboard?
import AppKit
import Carbon.HIToolbox

let path = "/tmp/watch.txt"
FileManager.default.createFile(atPath: path, contents: nil)
let file = FileHandle(forWritingAtPath: path)!
let started = Date()
func say(_ text: String) { file.write(Data((String(format: "%6.2f  ", Date().timeIntervalSince(started)) + text + "\n").utf8)) }

final class Watch: NSObject, NSApplicationDelegate {
    var kept: [Any] = []
    var lastFlags: [CGEventSourceStateID: UInt64] = [:]
    var lastCount: [String: UInt32] = [:]
    func applicationDidFinishLaunching(_ notification: Notification) {
        say("trusted \(AXIsProcessTrusted()), may listen \(CGPreflightListenEventAccess()), may post \(CGPreflightPostEventAccess())")
        kept.append(NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged) { say("MONITOR modifier: key \($0.keyCode), flags \(String($0.modifierFlags.rawValue, radix: 16))") } as Any)
        kept.append(NSEvent.addGlobalMonitorForEvents(matching: [.keyDown, .keyUp]) { say("MONITOR key: \($0.keyCode) \($0.type == .keyDown ? "down" : "up")") } as Any)
        kept.append(NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown]) { _ in say("MONITOR click") } as Any)
        // A shortcut of its own: control + option + V.
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in say("SHORTCUT pressed"); return noErr }, 1, &spec, nil, nil)
        var reference: EventHotKeyRef?
        let result = RegisterEventHotKey(UInt32(kVK_ANSI_V), UInt32(controlKey | optionKey), EventHotKeyID(signature: 1, id: 1), GetApplicationEventTarget(), 0, &reference)
        say("shortcut registered: \(result)")
        let timer = Timer(timeInterval: 0.008, repeats: true) { [self] _ in
            for state in [CGEventSourceStateID.combinedSessionState, .hidSystemState] {
                let flags = CGEventSource.flagsState(state).rawValue & 0xFFFF0000
                if flags != lastFlags[state, default: 0] { lastFlags[state] = flags; say("LOOKING \(state == .hidSystemState ? "hid" : "session"): flags \(String(flags, radix: 16))") }
                let count = CGEventSource.counterForEventType(state, eventType: .keyDown)
                let name = state == .hidSystemState ? "hid" : "session"
                if let last = lastCount[name], last != count { say("COUNTER \(name): \(count - last) more key press, last one \(String(format: "%.3f", CGEventSource.secondsSinceLastEventType(state, eventType: .keyDown))) s ago") }
                lastCount[name] = count
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        kept.append(timer)
        if ProcessInfo.processInfo.arguments.contains("taps") { taps() }
    }
    func taps() {
        for (name, options) in [("listening", CGEventTapOptions.listenOnly), ("changing", .defaultTap)] {
            for (what, type) in [("modifiers", CGEventType.flagsChanged), ("keys", .keyDown)] {
                let label = Unmanaged.passRetained("TAP \(name) \(what)" as NSString).toOpaque()
                let tap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: options, eventsOfInterest: 1 << type.rawValue, callback: { _, type, event, label in
                    say("\(Unmanaged<NSString>.fromOpaque(label!).takeUnretainedValue()): type \(type.rawValue) key \(event.getIntegerValueField(.keyboardEventKeycode))")
                    return Unmanaged.passUnretained(event)
                }, userInfo: label)
                say("tap \(name) \(what): \(tap == nil ? "refused" : "made")")
                if let tap { CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, tap, 0), .commonModes); CGEvent.tapEnable(tap: tap, enable: true); kept.append(tap) }
            }
        }
    }
}
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let watch = Watch()
app.delegate = watch
app.run()
