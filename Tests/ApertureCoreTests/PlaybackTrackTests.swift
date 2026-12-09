import XCTest
@testable import ApertureCore

final class PlaybackTrackTests: XCTestCase {
    func testUsesRealNonConsecutiveEngineIDsAndKeepsSelection() throws {
        let tracks = [["id": 2, "lang": "fra", "selected": false], ["id": 9, "lang": "eng", "selected": true]]
            .compactMap { PlaybackTrack(properties: $0) }
        XCTAssertEqual(tracks.map(\.id), [2, 9])
        XCTAssertEqual(tracks.first(where: \.selected)?.id, 9)
        XCTAssertNil(PlaybackTrack(properties: ["lang": "fra"]))
        XCTAssertNil(PlaybackTrack(properties: ["id": -1]))
    }

    func testContainerIndexIsIndependentOfEngineID() throws {
        let track = try XCTUnwrap(PlaybackTrack(properties: ["id": 9, "ffIndex": 4, "lang": "fra"]))
        XCTAssertEqual(track.id, 9)
        XCTAssertEqual(track.ffIndex, 4)
    }

    func testLabelsDistinguishCommentaryAndUnknownLanguages() throws {
        let commentary = try XCTUnwrap(PlaybackTrack(properties: ["id": 4, "lang": "fr", "title": "Commentaires", "codec": "aac", "channels": 2]))
        XCTAssertTrue(commentary.label.contains("Français"))
        XCTAssertTrue(commentary.label.contains("Commentaires"))
        XCTAssertEqual(commentary.detail, "AAC · 2 canaux")
        XCTAssertEqual(PlaybackTrack(properties: ["id": 7, "lang": "und"])?.label, "Piste 7")
    }

    func testExternalIdentitySurvivesEnumerationWithoutExposingURLInLabel() {
        let track = PlaybackTrack(properties: ["id": 12, "lang": "fr", "externalFilename": "/tmp/subtitles/5.srt"])
        XCTAssertEqual(track?.externalFilename, "/tmp/subtitles/5.srt")
        XCTAssertFalse(track?.label.contains("/tmp") ?? true)
    }
}
