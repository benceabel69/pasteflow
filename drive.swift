// A pair of hands for the tests on GitHub's Macs: presses keys, reads what's on screen, and is a small text
// window to paste into. Never run it on a Mac somebody is working on.
//
//   drive double cmd            two taps of a modifier
//   drive tap cmd+shift+3       a shortcut
//   drive hold cmd+v 700        a shortcut held for that many milliseconds
//   drive type "some text"      typing
//   drive windows PasteFlow     its windows on screen: layer, size, title
//   drive read PasteFlow        the words in its windows, as VoiceOver gets them
//   drive press PasteFlow Open  presses the button with that name
//   drive picture out.png "words"   a picture with these words, for reading text in pictures
//   drive copy out.png          puts a picture on the clipboard
//   drive clipboard             the clipboard's types and text
//   drive pad out.txt           a text window; everything typed or pasted into it is written to that file
//   drive idle                  seconds since the last key press or click
import AppKit
import ApplicationServices

let args = CommandLine.arguments
func give(_ index: Int) -> String { args.count > index ? args[index] : "" }
func fail(_ text: String) -> Never { FileHandle.standardError.write(Data((text + "\n").utf8)); exit(1) }

let modifiers: [String: (key: Int, flag: CGEventFlags)] = [
    "cmd": (55, .maskCommand), "shift": (56, .maskShift), "alt": (58, .maskAlternate), "ctrl": (59, .maskControl)]
let keys: [String: Int] = [
    "a": 0, "s": 1, "d": 2, "f": 3, "h": 4, "g": 5, "z": 6, "x": 7, "c": 8, "v": 9, "b": 11, "q": 12, "w": 13, "e": 14, "r": 15,
    "y": 16, "t": 17, "1": 18, "2": 19, "3": 20, "4": 21, "5": 23, "k": 40, "n": 45, "m": 46, "p": 35, "return": 36, "tab": 48,
    "space": 49, "delete": 51, "esc": 53, "down": 125, "up": 126, ",": 43]

func post(_ key: Int, _ isDown: Bool, _ flags: CGEventFlags) {
    guard let event = CGEvent(keyboardEventSource: CGEventSource(stateID: .hidSystemState), virtualKey: CGKeyCode(key), keyDown: isDown)
    else { fail("no event") }
    event.flags = flags
    event.post(tap: .cghidEventTap)
    usleep(35_000)
}

func shortcut(_ text: String, held milliseconds: UInt32 = 40) {
    let parts = text.lowercased().split(separator: "+").map(String.init)
    var flags: CGEventFlags = []
    let held = parts.dropLast().map { name -> (key: Int, flag: CGEventFlags) in
        guard let modifier = modifiers[name] else { fail("unknown key \(name)") }
        return modifier
    }
    guard let last = parts.last, let key = keys[last] else { fail("unknown key in \(text)") }
    for modifier in held { flags.insert(modifier.flag); post(modifier.key, true, flags) }
    post(key, true, flags)
    usleep(milliseconds * 1000)
    post(key, false, flags)
    for modifier in held.reversed() { flags.remove(modifier.flag); post(modifier.key, false, flags) }
}

func running(_ name: String) -> [NSRunningApplication] {
    NSWorkspace.shared.runningApplications.filter { $0.localizedName == name || $0.bundleIdentifier == name }
}

func value(_ element: AXUIElement, _ attribute: String) -> AnyObject? {
    var result: AnyObject?
    return AXUIElementCopyAttributeValue(element, attribute as CFString, &result) == .success ? result : nil
}

/// Everything below `element`, not deeper than a window ever is.
func walk(_ element: AXUIElement, depth: Int = 0, _ visit: (AXUIElement, Int) -> Bool) -> Bool {
    if visit(element, depth) { return true }
    guard depth < 40, let children = value(element, kAXChildrenAttribute) as? [AXUIElement] else { return false }
    for child in children where walk(child, depth: depth + 1, visit) { return true }
    return false
}

func words(of element: AXUIElement) -> String {
    [kAXTitleAttribute, kAXValueAttribute, kAXDescriptionAttribute, kAXPlaceholderValueAttribute]
        .compactMap { value(element, $0) as? String }.filter { !$0.isEmpty }.joined(separator: " | ")
}

final class Pad: NSObject, NSApplicationDelegate, NSTextViewDelegate {
    var window: NSWindow!
    let text = NSTextView(frame: NSRect(x: 0, y: 0, width: 560, height: 260))
    func applicationDidFinishLaunching(_ notification: Notification) {
        window = NSWindow(contentRect: NSRect(x: 60, y: 120, width: 560, height: 260), styleMask: [.titled, .closable], backing: .buffered, defer: false)
        window.title = "Pad"
        text.isRichText = false
        text.delegate = self
        text.isAutomaticQuoteSubstitutionEnabled = false
        window.contentView = text
        // ⌘V reaches a text view through the menu.
        let menu = NSMenu(), edit = NSMenuItem(), items = NSMenu(title: "Edit")
        items.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        items.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        items.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.submenu = items
        menu.addItem(NSMenuItem())
        menu.addItem(edit)
        NSApp.mainMenu = menu
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(text)
        NSApp.activate(ignoringOtherApps: true)
        write()
    }
    func textDidChange(_ notification: Notification) { write() }
    func write() { try? text.string.write(toFile: give(2), atomically: true, encoding: .utf8) }
}

switch give(1) {
case "double":
    guard let modifier = modifiers[give(2)] else { fail("which key?") }
    for _ in 0..<2 { post(modifier.key, true, modifier.flag); post(modifier.key, false, []); usleep(90_000) }
case "tap": shortcut(give(2))
case "hold": shortcut(give(2), held: UInt32(give(3)) ?? 700)
case "type":
    for character in give(2) {
        for isDown in [true, false] {
            let event = CGEvent(keyboardEventSource: CGEventSource(stateID: .hidSystemState), virtualKey: 0, keyDown: isDown)
            var units = Array(String(character).utf16)
            event?.keyboardSetUnicodeString(stringLength: units.count, unicodeString: &units)
            event?.flags = []
            event?.post(tap: .cghidEventTap)
            usleep(20_000)
        }
    }
case "windows":
    let all = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
    var count = 0
    for window in all where window[kCGWindowOwnerName as String] as? String == give(2) {
        let bounds = window[kCGWindowBounds as String] as? [String: Double] ?? [:]
        let alpha = window[kCGWindowAlpha as String] as? Double ?? 1
        guard alpha > 0.01 else { continue }
        count += 1
        print("layer \(window[kCGWindowLayer as String] ?? "?"), \(Int(bounds["Width"] ?? 0))x\(Int(bounds["Height"] ?? 0)) at \(Int(bounds["X"] ?? 0)),\(Int(bounds["Y"] ?? 0)), \(window[kCGWindowName as String] ?? "no title")")
    }
    exit(count > 0 ? 0 : 1)
case "read", "press":
    guard let app = running(give(2)).first else { fail("\(give(2)) isn't running") }
    let root = AXUIElementCreateApplication(app.processIdentifier)
    var roots = (value(root, kAXWindowsAttribute) as? [AXUIElement]) ?? []
    if roots.isEmpty { roots = [root] }
    if give(1) == "read" {
        for item in roots {
            _ = walk(item) { element, depth in
                let text = words(of: element)
                if !text.isEmpty { print(String(repeating: " ", count: min(depth, 12)) + "\(value(element, kAXRoleAttribute) as? String ?? "?"): \(text.replacingOccurrences(of: "\n", with: " ⏎ ").prefix(160))") }
                return false
            }
        }
        exit(0)
    }
    for item in roots where walk(item, { element, _ in
        guard value(element, kAXRoleAttribute) as? String == kAXButtonRole, words(of: element).split(separator: "|")
            .contains(where: { $0.trimmingCharacters(in: .whitespaces) == give(3) }) else { return false }
        return AXUIElementPerformAction(element, kAXPressAction as CFString) == .success
    }) { exit(0) }
    fail("no button \(give(3))")
case "picture":
    let size = NSSize(width: 900, height: 200)
    guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 900, pixelsHigh: 200, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                                     isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { fail("no picture") }
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSColor.white.setFill()
    NSRect(origin: .zero, size: size).fill()
    (give(3) as NSString).draw(at: NSPoint(x: 40, y: 70), withAttributes: [.font: NSFont.systemFont(ofSize: 48), .foregroundColor: NSColor.black])
    try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: give(2)))
case "copy":
    guard let data = FileManager.default.contents(atPath: give(2)) else { fail("no such file") }
    NSPasteboard.general.clearContents()
    NSPasteboard.general.setData(data, forType: .png)
case "clipboard":
    print((NSPasteboard.general.types ?? []).map(\.rawValue).joined(separator: ", "))
    print((NSPasteboard.general.string(forType: .string) ?? "").prefix(200))
case "pad":
    let app = NSApplication.shared, pad = Pad()
    app.setActivationPolicy(.regular)
    app.delegate = pad
    app.run()
case "idle":
    print(Int(CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: CGEventType(rawValue: ~0)!)))
default: fail("What should I do?")
}
