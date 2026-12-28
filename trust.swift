// Writes down once a second what an app may do, in every way macOS lets an app ask.
import AppKit
let path = "/tmp/trust.txt"
FileManager.default.createFile(atPath: path, contents: nil)
let file = FileHandle(forWritingAtPath: path)!
let start = Date()
var before = ""
func mayTap(_ options: CGEventTapOptions) -> Bool {
    guard let tap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: options,
                                      eventsOfInterest: 1 << CGEventMask(CGEventType.keyDown.rawValue),
                                      callback: { _, _, event, _ in Unmanaged.passUnretained(event) }, userInfo: nil) else { return false }
    CFMachPortInvalidate(tap)
    return true
}
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
for name in ["com.apple.accessibility.api", "com.apple.tcc.access.changed"] {
    DistributedNotificationCenter.default().addObserver(forName: Notification.Name(name), object: nil, queue: .main) { _ in
        file.write(Data(String(format: "%5.1f  notice %@\n", Date().timeIntervalSince(start), name).utf8))
    }
}
Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
    let now = "trusted=\(AXIsProcessTrusted()) with options=\(AXIsProcessTrustedWithOptions(nil)) may post=\(CGPreflightPostEventAccess()) may listen=\(CGPreflightListenEventAccess()) tap=\(mayTap(.defaultTap)) listening tap=\(mayTap(.listenOnly))"
    if now != before { file.write(Data((String(format: "%5.1f  ", Date().timeIntervalSince(start)) + now + "\n").utf8)) }
    before = now
}
app.run()
