// Copyright 2026 Aperture contributors. SPDX-License-Identifier: GPL-3.0-only
// Transcode a silent demonstration clip to 1280x720 H.264, approximately 2 Mbit/s.
// swift Scripts/compress_demo.swift input.mp4 output.mp4
import Foundation
import AVFoundation
import CoreVideo

guard CommandLine.arguments.count == 3 else { fatalError("Usage: swift Scripts/compress_demo.swift input.mp4 output.mp4") }
let asset = AVURLAsset(url: URL(fileURLWithPath: CommandLine.arguments[1]))
guard let track = asset.tracks(withMediaType: .video).first else { fatalError("No video track") }
guard asset.tracks(withMediaType: .audio).isEmpty else { fatalError("This script accepts silent clips only; audio would otherwise be lost") }
let reader = try AVAssetReader(asset: asset)
let composition = AVMutableVideoComposition()
composition.renderSize = CGSize(width: 1280, height: 720)
composition.frameDuration = CMTime(value: 1001, timescale: 30000)
let instruction = AVMutableVideoCompositionInstruction()
instruction.timeRange = CMTimeRange(start: .zero, duration: asset.duration)
let layer = AVMutableVideoCompositionLayerInstruction(assetTrack: track)
let transformed = CGRect(origin: .zero, size: track.naturalSize).applying(track.preferredTransform)
let scale = min(1280 / abs(transformed.width), 720 / abs(transformed.height))
let x = (1280 - abs(transformed.width) * scale) / 2
let y = (720 - abs(transformed.height) * scale) / 2
let transform = track.preferredTransform.concatenating(CGAffineTransform(translationX: -transformed.minX, y: -transformed.minY)).concatenating(CGAffineTransform(scaleX: scale, y: scale)).concatenating(CGAffineTransform(translationX: x, y: y))
layer.setTransform(transform, at: .zero)
instruction.layerInstructions = [layer]
composition.instructions = [instruction]
let output = AVAssetReaderVideoCompositionOutput(videoTracks: [track], videoSettings: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange])
output.videoComposition = composition
reader.add(output)
let writer = try AVAssetWriter(outputURL: URL(fileURLWithPath: CommandLine.arguments[2]), fileType: .mp4)
writer.shouldOptimizeForNetworkUse = true
let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
 AVVideoCodecKey: AVVideoCodecType.h264,
 AVVideoWidthKey: 1280, AVVideoHeightKey: 720,
 AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 2_000_000, AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel, AVVideoMaxKeyFrameIntervalKey: 60]
])
input.expectsMediaDataInRealTime = false
writer.add(input)
guard writer.startWriting(), reader.startReading() else { fatalError("Cannot start transcode") }
writer.startSession(atSourceTime: .zero)
var frames = 0
while let sample = output.copyNextSampleBuffer() {
 while !input.isReadyForMoreMediaData {
  guard writer.status == .writing else { fatalError(String(describing: writer.error)) }
  Thread.sleep(forTimeInterval: 0.002)
 }
 guard input.append(sample) else { fatalError(String(describing: writer.error)) }
 frames += 1
}
guard reader.status == .completed else { fatalError(String(describing: reader.error)) }
input.markAsFinished()
let semaphore = DispatchSemaphore(value: 0)
writer.finishWriting { semaphore.signal() }
semaphore.wait()
guard writer.status == .completed else { fatalError(String(describing: writer.error)) }
print("Compressed \(frames) frames, \(asset.duration.seconds) seconds, 1280x720 H.264")
