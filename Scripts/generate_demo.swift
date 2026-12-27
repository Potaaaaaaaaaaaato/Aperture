// Copyright 2026 Aperture contributors. SPDX-License-Identifier: GPL-3.0-only
// Original silent animation. No third-party footage, artwork or music.
// swift Scripts/generate_demo.swift /path/to/sample.mp4
import AVFoundation
import CoreGraphics
import CoreText
import CoreVideo
import Foundation

guard CommandLine.arguments.count == 2 else { fatalError("Usage: swift Scripts/generate_demo.swift output.mp4") }
let destination = URL(fileURLWithPath: CommandLine.arguments[1])
let writer = try AVAssetWriter(outputURL: destination, fileType: .mp4)
let width = 960, height = 540, fps = 24, duration = 32
let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
    AVVideoCodecKey: AVVideoCodecType.h264,
    AVVideoWidthKey: width, AVVideoHeightKey: height,
    AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 1_500_000]
])
let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
    kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
    kCVPixelBufferWidthKey as String: width, kCVPixelBufferHeightKey as String: height,
    kCVPixelBufferCGImageCompatibilityKey as String: true,
    kCVPixelBufferCGBitmapContextCompatibilityKey as String: true
])
writer.add(input)
guard writer.startWriting() else { fatalError(String(describing: writer.error)) }
writer.startSession(atSourceTime: .zero)
let colors = CGColorSpaceCreateDeviceRGB()
for frame in 0..<(fps * duration) {
    while !input.isReadyForMoreMediaData { Thread.sleep(forTimeInterval: 0.002) }
    var buffer: CVPixelBuffer?
    precondition(CVPixelBufferPoolCreatePixelBuffer(kCFAllocatorDefault, adaptor.pixelBufferPool!, &buffer) == kCVReturnSuccess)
    let pixelBuffer = buffer!
    CVPixelBufferLockBaseAddress(pixelBuffer, [])
    let context = CGContext(data: CVPixelBufferGetBaseAddress(pixelBuffer), width: width, height: height,
        bitsPerComponent: 8, bytesPerRow: CVPixelBufferGetBytesPerRow(pixelBuffer), space: colors,
        bitmapInfo: CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue)!
    let t = Double(frame) / Double(fps)
    let gradient = CGGradient(colorsSpace: colors, colors: [
        CGColor(red: 0.035, green: 0.045, blue: 0.10, alpha: 1),
        CGColor(red: 0.17, green: 0.08, blue: 0.29, alpha: 1)
    ] as CFArray, locations: [0, 1])!
    context.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: width, y: height), options: [])
    context.saveGState()
    context.translateBy(x: CGFloat(width) / 2, y: 310)
    context.rotate(by: t * 0.16)
    for index in 0..<6 {
        context.saveGState()
        context.rotate(by: Double(index) * .pi / 3)
        context.setStrokeColor(CGColor(red: 0.60, green: 0.55 + 0.15 * sin(t), blue: 1, alpha: 0.9))
        context.setLineWidth(4)
        let radius = 65 + 9 * sin(t * 0.8)
        context.strokeEllipse(in: CGRect(x: radius - 120, y: -90, width: 180, height: 180))
        context.restoreGState()
    }
    context.restoreGState()
    func label(_ text: String, y: CGFloat, size: CGFloat) {
        let font = CTFontCreateWithName("Helvetica" as CFString, size, nil)
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: [
            NSAttributedString.Key(kCTFontAttributeName as String): font,
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): CGColor(gray: 1, alpha: 0.92)
        ]))
        let bounds = CTLineGetBoundsWithOptions(line, [])
        context.textPosition = CGPoint(x: (CGFloat(width) - bounds.width) / 2, y: y)
        CTLineDraw(line, context)
    }
    label("APERTURE", y: 110, size: 36)
    label("Animation de démonstration • \(Int(t)) / \(duration) s", y: 64, size: 19)
    context.setFillColor(CGColor(red: 0.65, green: 0.60, blue: 1, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: Double(width) * t / Double(duration), height: 4))
    CVPixelBufferUnlockBaseAddress(pixelBuffer, [])
    guard adaptor.append(pixelBuffer, withPresentationTime: CMTime(value: Int64(frame), timescale: Int32(fps))) else { fatalError(String(describing: writer.error)) }
}
input.markAsFinished()
let semaphore = DispatchSemaphore(value: 0)
writer.finishWriting { semaphore.signal() }
semaphore.wait()
guard writer.status == .completed else { fatalError(String(describing: writer.error)) }
print("Original silent animation written to \(destination.lastPathComponent)")
