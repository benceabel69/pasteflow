// What may an app without any permission do with a file somebody copied in Finder, and when does macOS ask?
// Only for GitHub's throwaway Macs.
//
//   fileprobe windows              every window on screen
//   fileprobe types                what's on the clipboard
//   fileprobe picture out.png      a small picture
//   fileprobe app <out> <steps> <paths…>   inside a bundle that was started with `open`
import AppKit
import QuickLookThumbnailing

let args = CommandLine.arguments
func give(_ index: Int) -> String { args.count > index ? args[index] : "" }

/// The steps an app takes, each written down before it's tried, so that one that never comes back can be seen.
@MainActor final class Steps: NSObject, NSApplicationDelegate {
    let out = give(2), steps = give(3).split(separator: ",").map(String.init), paths = Array(args.dropFirst(4))
    var url: URL?

    func say(_ text: String) {
        let line = Data(text.utf8)
        if let handle = FileHandle(forWritingAtPath: out) { handle.seekToEndOfFile(); handle.write(line); try? handle.close() } else { try? line.write(to: URL(fileURLWithPath: out)) }
    }
    func step(_ name: String, _ work: () -> String) {
        say("      \(name): ")
        let began = Date(), result = work()
        say("\(result) (\(Int(Date().timeIntervalSince(began) * 1000)) ms)\n")
    }
    func read(_ url: URL) -> String {
        do { return "read \(try Data(contentsOf: url).count) bytes" } catch { return "NO: \((error as NSError).domain) \((error as NSError).code), \(((error as NSError).userInfo[NSUnderlyingErrorKey] as? NSError)?.code ?? 0)" }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { self.run() }
    }
    func run() {
        let board = NSPasteboard.general
        for name in steps {
            switch name {
            case "path": url = URL(fileURLWithPath: paths[0])
            case "other": step("another file in the same folder") { read(URL(fileURLWithPath: paths[1])) }
            case "string":
                step("the address as text") {
                    let text = board.string(forType: .fileURL)
                    url = text.flatMap { URL(string: $0) }
                    return text ?? "none"
                }
                step("its path") {
                    guard let given = url else { return "none" }
                    url = (given as NSURL).filePathURL ?? given
                    return url?.path ?? "none"
                }
            case "names": step("the list of names") {
                let list = board.propertyList(forType: NSPasteboard.PasteboardType("NSFilenamesPboardType")) as? [String]
                if let first = list?.first { url = URL(fileURLWithPath: first) }
                return "\(list ?? [])"
            }
            case "objects": step("the addresses as objects") {
                let urls = board.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL] ?? []
                url = urls.first
                return "\(urls.map(\.path)), reference: \(urls.first.map { ($0 as NSURL).isFileReferenceURL() } ?? false)"
            }
            case "stat":
                guard let url else { continue }
                step("lstat") { var info = stat(); return lstat(url.path, &info) == 0 ? "size \(info.st_size), regular \(info.st_mode & S_IFMT == S_IFREG), flags \(info.st_flags)" : "NO: \(errno)" }
                step("access(R_OK)") { access(url.path, R_OK) == 0 ? "yes" : "NO: \(errno)" }
                step("fileExists") { "\(FileManager.default.fileExists(atPath: url.path))" }
                step("isReadableFile") { "\(FileManager.default.isReadableFile(atPath: url.path))" }
                step("resourceValues") {
                    do {
                        let values = try url.resourceValues(forKeys: [.isRegularFileKey, .isDirectoryKey, .isPackageKey, .fileSizeKey, .contentTypeKey, .localizedNameKey, .volumeIsLocalKey, .isUbiquitousItemKey])
                        return "\(values.contentType?.identifier ?? "?"), \(values.fileSize ?? -1) bytes, \(values.localizedName ?? "?")"
                    } catch { return "NO: \(error.localizedDescription)" }
                }
                step("getxattr") { "\(getxattr(url.path, "com.apple.metadata:kMDItemIsScreenCapture", nil, 0, 0, 0))" }
            case "gone":
                guard let url else { continue }
                let missing = url.deletingLastPathComponent().appendingPathComponent("not there.pdf")
                step("fileExists of a file that's gone") { "\(FileManager.default.fileExists(atPath: missing.path))" }
                step("lstat of it") { var info = stat(); return lstat(missing.path, &info) == 0 ? "there" : "NO: \(errno)" }
            case "icon":
                guard let url else { continue }
                step("its icon") { let icon = NSWorkspace.shared.icon(forFile: url.path); return "\(icon.representations.count) sizes, drawn \(icon.tiffRepresentation?.count ?? 0)" }
            case "thumb":
                guard let url else { continue }
                step("Quick Look's picture of it") {
                    let request = QLThumbnailGenerator.Request(fileAt: url, size: CGSize(width: 200, height: 200), scale: 2, representationTypes: .all)
                    var result: String?
                    QLThumbnailGenerator.shared.generateBestRepresentation(for: request) { picture, error in
                        let text = picture.map { "type \($0.type.rawValue), \($0.cgImage.width)x\($0.cgImage.height)" } ?? "NO: \(error.map { "\($0)" } ?? "nothing")"
                        DispatchQueue.main.async { result = text }
                    }
                    let end = Date().addingTimeInterval(8)
                    while result == nil, Date() < end { RunLoop.main.run(until: Date().addingTimeInterval(0.05)) }
                    return result ?? "no answer"
                }
            case "read":
                guard let url else { continue }
                step("the file itself") { read(url) }
            case "picture": step("as NSImage") { url.flatMap { NSImage(contentsOf: $0) }.map { "\($0.size)" } ?? "NO" }
            case "folder":
                guard let url else { continue }
                step("the folder's list") { do { return "\(try FileManager.default.contentsOfDirectory(atPath: url.deletingLastPathComponent().path).count) names" } catch { return "NO: \((error as NSError).code)" } }
            case "write": step("putting its address on the clipboard") {
                board.clearContents()
                return "\(board.writeObjects(paths.map { URL(fileURLWithPath: $0) as NSURL }))"
            }
            case "writeitem": step("the same as items with a picture") {
                board.clearContents()
                let item = NSPasteboardItem()
                item.setString(url?.absoluteString ?? "", forType: .fileURL)
                item.setString("words", forType: .string)
                return "\(board.writeObjects([item]))"
            }
            case "reveal": step("showing it in Finder") { NSWorkspace.shared.activateFileViewerSelecting([url!]); return "done" }
            case "open": step("opening it") { "\(NSWorkspace.shared.open(url!))" }
            case "wait": RunLoop.main.run(until: Date().addingTimeInterval(2))
            default: say("      ? \(name)\n")
            }
        }
        say("      done\n")
        exit(0)
    }
}

switch give(1) {
case "windows":
    let all = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
    for window in all {
        let owner = window[kCGWindowOwnerName as String] as? String ?? "?", layer = window[kCGWindowLayer as String] as? Int ?? 0
        let b = window[kCGWindowBounds as String] as? [String: Double] ?? [:]
        guard layer > -1000, ![24, 25].contains(layer), (window[kCGWindowAlpha as String] as? Double ?? 1) > 0.01, !["Dock", "Window Server", "SystemUIServer"].contains(owner) else { continue }
        print("\(owner) \(Int(b["Width"] ?? 0))x\(Int(b["Height"] ?? 0))")
    }
case "types":
    let board = NSPasteboard.general
    for (index, item) in (board.pasteboardItems ?? []).enumerated() {
        print("      item \(index + 1): " + item.types.map { type in "\(type.rawValue) [\(item.data(forType: type)?.count ?? -1)]" }.joined(separator: ", "))
        for type in [NSPasteboard.PasteboardType.fileURL, .string, .URL] { if let text = item.string(forType: type) { print("         \(type.rawValue) = \(text.prefix(150))") } }
    }
    print("      all: " + (board.types ?? []).map(\.rawValue).joined(separator: ", "))
case "text":
    NSPasteboard.general.clearContents()
    NSPasteboard.general.setString("only words", forType: .string)
case "picture":
    let picture = NSImage(size: NSSize(width: 400, height: 200), flipped: true) { rect in
        NSColor.systemTeal.setFill()
        rect.fill()
        ("Blue whale" as NSString).draw(at: NSPoint(x: 40, y: 70), withAttributes: [.font: NSFont.systemFont(ofSize: 48)])
        return true
    }
    try! NSBitmapImageRep(data: picture.tiffRepresentation!)!.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: give(2)))
case "app":
    MainActor.assumeIsolated {
        let app = NSApplication.shared, steps = Steps()
        app.setActivationPolicy(.accessory)
        app.delegate = steps
        app.run()
    }
default: print("What should I do?"); exit(1)
}
