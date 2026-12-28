// Presses a key that doesn't exist right at the second press of Command: does Siri give up then?
import AppKit
var lastPress = 0.0, releases = 0
let tap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .listenOnly, eventsOfInterest: 1 << CGEventType.flagsChanged.rawValue, callback: { _, _, event, _ in
    let now = ProcessInfo.processInfo.systemUptime
    if event.flags.contains(.maskCommand) {
        if now - lastPress < 0.5 {
            for isDown in [true, false] {
                let nothing = CGEvent(keyboardEventSource: CGEventSource(stateID: .combinedSessionState), virtualKey: 127, keyDown: isDown)
                nothing?.flags = .maskCommand
                nothing?.post(tap: CommandLine.arguments.contains("hid") ? .cghidEventTap : .cgSessionEventTap)
            }
            print("pressed nothing \(Int((now - lastPress) * 1000)) ms after the first press"); fflush(stdout)
        }
        lastPress = now
    }
    return Unmanaged.passUnretained(event)
}, userInfo: nil)
guard let tap else { print("no tap"); exit(1) }
CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, tap, 0), .commonModes)
CGEvent.tapEnable(tap: tap, enable: true)
print("listening"); fflush(stdout)
RunLoop.main.run(until: Date().addingTimeInterval(20))
