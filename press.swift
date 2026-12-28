// press <seconds>: types an x every 0.15 seconds and taps Command every tenth time. press notice: says what System Settings says.
import AppKit
if CommandLine.arguments[1] == "notice" {
    DistributedNotificationCenter.default().postNotificationName(.init("com.apple.accessibility.api"), object: nil, userInfo: nil, deliverImmediately: true)
    RunLoop.main.run(until: Date() + 0.3); exit(0)
}
let end = Date() + Double(CommandLine.arguments[1])!, source = CGEventSource(stateID: .hidSystemState)
var n = 0
while Date() < end {
    n += 1
    for down in [true, false] { CGEvent(keyboardEventSource: source, virtualKey: 7, keyDown: down)?.post(tap: .cghidEventTap); usleep(20_000) }
    if n % 10 == 0 {
        for down in [true, false] {
            let event = CGEvent(keyboardEventSource: source, virtualKey: 55, keyDown: down)
            event?.flags = down ? .maskCommand : []
            event?.post(tap: .cghidEventTap); usleep(20_000)
        }
    }
    usleep(110_000)
}
