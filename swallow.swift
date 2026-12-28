// While a tap swallows V: which of macOS's tables says that V is down?
import AppKit
func state(_ when: String) {
    print("\(when): hid \(CGEventSource.keyState(.hidSystemState, key: 9)), session \(CGEventSource.keyState(.combinedSessionState, key: 9))"); fflush(stdout)
}
let tap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap, eventsOfInterest: 1 << CGEventType.keyDown.rawValue | 1 << CGEventType.keyUp.rawValue, callback: { _, type, event, _ in
    guard event.getIntegerValueField(.keyboardEventKeycode) == 9, event.flags.contains(.maskCommand) else { return Unmanaged.passUnretained(event) }
    let isRepeat = event.getIntegerValueField(.keyboardEventAutorepeat) != 0
    state(type == .keyDown ? (isRepeat ? "again, repeated" : "V went down") : "V went up")
    if type == .keyDown, !isRepeat { for t in [0.05, 0.2, 0.38] { DispatchQueue.main.asyncAfter(deadline: .now() + t) { state("  \(t) s later") } } }
    return nil
}, userInfo: nil)
guard let tap else { print("no tap"); exit(1) }
CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, tap, 0), .commonModes)
CGEvent.tapEnable(tap: tap, enable: true)
print("listening"); fflush(stdout)
RunLoop.main.run(until: Date().addingTimeInterval(8))
