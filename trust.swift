// Writes down once a second what an app may do, in every way macOS lets an app ask. From second 6 on it also tries a tap.
import AppKit
let path = "/tmp/trust.txt"
FileManager.default.createFile(atPath: path, contents: nil)
let file = FileHandle(forWritingAtPath: path)!
let start = Date()
var before = "", windowsBefore = ""
func write(_ text: String) { file.write(Data((String(format: "%5.1f  ", Date().timeIntervalSince(start)) + text + "\n").utf8)) }
func mayTap(_ options: CGEventTapOptions) -> Bool {
    guard let tap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: options,
                                      eventsOfInterest: 1 << CGEventMask(CGEventType.keyDown.rawValue),
                                      callback: { _, _, event, _ in Unmanaged.passUnretained(event) }, userInfo: nil) else { return false }
    CFMachPortInvalidate(tap)
    return true
}
/// Whose windows are on the screen: a question of macOS would be new.
func windows() -> String {
    let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
    return Set(list.compactMap { $0[kCGWindowOwnerName as String] as? String }).sorted().joined(separator: ", ")
}
func press(_ key: CGKeyCode) {
    let source = CGEventSource(stateID: .combinedSessionState)
    for down in [true, false] { CGEvent(keyboardEventSource: source, virtualKey: key, keyDown: down)?.post(tap: .cghidEventTap) }
}
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
for name in ["com.apple.accessibility.api", "com.apple.tcc.access.changed"] {
    DistributedNotificationCenter.default().addObserver(forName: Notification.Name(name), object: nil, queue: .main) { _ in write("notice \(name)") }
}
Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
    let taps = Date().timeIntervalSince(start) > 6
    if taps, before.hasSuffix("tap=not tried") { write("now it tries taps") }
    let now = "trusted=\(AXIsProcessTrusted()) may post=\(CGPreflightPostEventAccess()) may listen=\(CGPreflightListenEventAccess()) tap=\(taps ? String(mayTap(.defaultTap)) : "not tried")"
    if now != before { write(now) }
    before = now
    let shown = windows()
    if shown != windowsBefore { write("windows of: " + shown) }
    windowsBefore = shown
    // "press 7": presses that key, "notice": says that accessibility changed, as System Settings does.
    guard let order = try? String(contentsOfFile: "/tmp/order.txt", encoding: .utf8) else { return }
    try? FileManager.default.removeItem(atPath: "/tmp/order.txt")
    let words = order.split(whereSeparator: \.isWhitespace)
    if words.first == "press", words.count > 1, let key = UInt16(words[1]) { press(key); write("pressed \(key)") }
    if words.first == "notice" {
        DistributedNotificationCenter.default().postNotificationName(Notification.Name("com.apple.accessibility.api"), object: nil, userInfo: nil, deliverImmediately: true)
        write("said so itself")
    }
}
app.run()
