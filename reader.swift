// Can this Mac read text in a picture, and on which part of it?
import AppKit
import CoreML
import Vision
import VisionKit

func picture(_ words: String) -> CGImage {
    let context = CGContext(data: nil, width: 900, height: 200, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    context.setFillColor(.white); context.fill(CGRect(x: 0, y: 0, width: 900, height: 200))
    NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
    (words as NSString).draw(at: NSPoint(x: 40, y: 80), withAttributes: [.font: NSFont.systemFont(ofSize: 44), .foregroundColor: NSColor.black])
    return context.makeImage()!
}
let image = picture("Invoice 2048 paid")

func read(_ name: String, _ prepare: (VNRecognizeTextRequest) throws -> Void) {
    let request = VNRecognizeTextRequest()
    let start = Date()
    do {
        try prepare(request)
        try VNImageRequestHandler(cgImage: image).perform([request])
        let words = (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: " / ")
        print("\(name): \"\(words)\" after \(String(format: "%.2f", Date().timeIntervalSince(start))) s")
    } catch {
        print("\(name): FAILED after \(String(format: "%.2f", Date().timeIntervalSince(start))) s: \(error)")
    }
}
func onProcessor(_ request: VNRecognizeTextRequest) throws {
    for (stage, devices) in try request.supportedComputeStageDevices {
        let cpu = devices.first { if case .cpu = $0 { return true } else { return false } }
        print("   \(stage.rawValue): \(devices.map { String(describing: $0).prefix(24) }) -> \(cpu == nil ? "no processor" : "processor")")
        if let cpu { request.setComputeDevice(cpu, for: stage) }
    }
}
read("accurate") { $0.recognitionLevel = .accurate }
read("accurate, on the processor") { $0.recognitionLevel = .accurate; try onProcessor($0) }
read("accurate, usesCPUOnly") { $0.recognitionLevel = .accurate; $0.usesCPUOnly = true }
read("fast") { $0.recognitionLevel = .fast }
read("fast, on the processor") { $0.recognitionLevel = .fast; try onProcessor($0) }
for revision in VNRecognizeTextRequest.supportedRevisions { read("accurate, revision \(revision)") { $0.recognitionLevel = .accurate; $0.revision = revision } }
for revision in VNRecognizeTextRequest.supportedRevisions { read("accurate, revision \(revision), on the processor") { $0.recognitionLevel = .accurate; $0.revision = revision; $0.usesCPUOnly = true } }
print("Live Text supported: \(ImageAnalyzer.isSupported)")
let done = DispatchSemaphore(value: 0)
Task { @MainActor in
    do {
        let analysis = try await ImageAnalyzer().analyze(NSImage(cgImage: image, size: .zero), orientation: .up, configuration: .init(.text))
        print("Live Text: \"\(analysis.transcript)\"")
    } catch { print("Live Text: FAILED: \(error)") }
    exit(0)
}
RunLoop.main.run(until: Date().addingTimeInterval(40))
