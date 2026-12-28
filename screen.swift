// Every window on the screen that isn't the desktop, the Dock or the menu bar.
import AppKit
let all = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
for window in all {
    let owner = window[kCGWindowOwnerName as String] as? String ?? "?", layer = window[kCGWindowLayer as String] as? Int ?? 0
    let b = window[kCGWindowBounds as String] as? [String: Double] ?? [:]
    guard layer > -1000, (window[kCGWindowAlpha as String] as? Double ?? 1) > 0.01, !["Dock", "Window Server", "SystemUIServer"].contains(owner), layer != 25, layer != 24 else { continue }
    print("   \(owner): layer \(layer), \(Int(b["Width"] ?? 0))x\(Int(b["Height"] ?? 0)) at \(Int(b["X"] ?? 0)),\(Int(b["Y"] ?? 0))")
}
print("   in front: \(NSWorkspace.shared.frontmostApplication?.localizedName ?? "nobody")")
