// What macOS itself does with two taps of Command: the live state of its own shortcut for typing to Siri (176).
import Foundation
typealias Enabled = @convention(c) (Int32) -> Bool
typealias Value = @convention(c) (Int32, UnsafeMutablePointer<UInt16>, UnsafeMutablePointer<UInt16>, UnsafeMutablePointer<UInt32>) -> Int32
typealias Switch = @convention(c) (Int32, Bool) -> Int32
let sky = dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight", RTLD_NOW)
if CommandLine.arguments.count == 3, let id = Int32(CommandLine.arguments[2]), let s = dlsym(sky, "CGSSetSymbolicHotKeyEnabled") ?? dlsym(sky, "SLSSetSymbolicHotKeyEnabled") {
    print("switching \(id) \(CommandLine.arguments[1]): \(unsafeBitCast(s, to: Switch.self)(id, CommandLine.arguments[1] == "on"))")
    exit(0)
}
for id in [160, 162, 164, 175, 176, 177, 178, 179, 180, 184, 190, 222, 223, 224, 225, 226, 227, 228, 229, 230] as [Int32] {
    guard let e = dlsym(sky, "CGSIsSymbolicHotKeyEnabled") ?? dlsym(sky, "SLSIsSymbolicHotKeyEnabled"),
          let v = dlsym(sky, "CGSGetSymbolicHotKeyValue") ?? dlsym(sky, "SLSGetSymbolicHotKeyValue") else { print("no symbols"); break }
    var a: UInt16 = 0, b: UInt16 = 0, c: UInt32 = 0
    let ok = unsafeBitCast(v, to: Value.self)(id, &a, &b, &c)
    print("hotkey \(id): enabled \(unsafeBitCast(e, to: Enabled.self)(id)), result \(ok), character \(a), key \(b), modifiers \(String(c, radix: 16))")
}
let all = CFPreferencesCopyAppValue("AppleSymbolicHotKeys" as CFString, "com.apple.symbolichotkeys" as CFString) as? [String: Any]
print("in the settings file: 176 = \(all?["176"].map { "\($0)" } ?? "nothing")".replacingOccurrences(of: "\n", with: " "))
