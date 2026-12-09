import XCTest
@testable import ApertureCore

final class PlaybackDiagnosticTests: XCTestCase {
    func testOnlyUsefulDecoderSnapshotIsDisplayed() {
        let lines = PlaybackDiagnostic.lines(method: "Transcode", quality: .balanced, info: [
            "videoCodec": "h264", "videoWidth": 1920, "videoHeight": 1080,
            "fps": 23.976, "audioCodec": "aac", "hwdec": "videotoolbox",
            "cacheSeconds": 8, "droppedFrames": 12
        ])
        XCTAssertEqual(lines.count, 4)
        XCTAssertTrue(lines[0].contains("Transcodage"))
        XCTAssertTrue(lines[0].contains("Plafond configuré : 8 Mbit/s"))
        XCTAssertTrue(lines[1].contains("1920 × 1080"))
        XCTAssertEqual(lines[2], "Audio : AAC")
        XCTAssertEqual(lines[3], "Décodage : VideoToolbox")
    }

    func testUnknownSensitiveFieldsAndMalformedValuesNeverReachDisplay() {
        let lines = PlaybackDiagnostic.lines(method: "DirectPlay", quality: .standard, info: [
            "url": "https://example.org?token=secret", "headers": "Authorization secret",
            "videoCodec": "https://example.org/secret", "audioCodec": "Authorization: secret",
            "fps": Double.infinity, "videoWidth": -1, "videoHeight": 1080, "hwdec": "secret/path"
        ])
        XCTAssertEqual(lines, ["Lecture directe · Plafond configuré : 20 Mbit/s"])
        XCTAssertEqual(PlaybackDiagnostic.lines(method: "DirectStream", quality: .economical, info: [:]).first, "Remuxage · Plafond configuré : 4 Mbit/s")
        XCTAssertEqual(PlaybackDiagnostic.lines(method: nil, quality: .standard, info: [:]), ["Vidéo embarquée"])
    }
}
