// Writes down every key that arrives in this session.
import AppKit
let file = FileHandle.standardOutput
guard let tap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .tailAppendEventTap, options: .listenOnly,
                                  eventsOfInterest: 1 << CGEventMask(CGEventType.keyDown.rawValue),
                                  callback: { _, _, event, _ in
                                      FileHandle.standardOutput.write(Data("heard \(event.getIntegerValueField(.keyboardEventKeycode))\n".utf8))
                                      return Unmanaged.passUnretained(event)
                                  }, userInfo: nil) else { print("no tap"); exit(1) }
CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, tap, 0), .commonModes)
CFRunLoopRun()
