import XCTest
@testable import ApertureCore

final class ApertureCoreTests: XCTestCase {
    func testBasePathAndSearchCharactersArePreserved() throws {
        let server = try ServerAddress("  https://EXAMPLE.org/jellyfin/ \n")
        let result = try server.endpoint("Items", query: [URLQueryItem(name: "searchTerm", value: "A&B + été")])
        XCTAssertEqual(result.path, "/jellyfin/Items")
        XCTAssertEqual(URLComponents(url: result, resolvingAgainstBaseURL: false)?.queryItems?.first?.value, "A&B + été")
        XCTAssertEqual(result.host, "example.org")
    }

    func testServerRejectsEmbeddedCredentialsAndInvalidSchemes() {
        for value in ["example.org", "ftp://example.org", "https://user:secret@example.org", "https://example.org?token=secret", "https://example.org/#token", "https://example.org:0"] {
            XCTAssertThrowsError(try ServerAddress(value), value)
        }
    }

    func testServerCredentialsStayInsideTheirOriginAndBasePath() throws {
        let server = try ServerAddress("https://example.org/jellyfin")
        for value in ["https://example.org.evil.test/jellyfin/Items", "http://example.org/jellyfin/Items", "https://example.org:8443/jellyfin/Items", "https://example.org/jellyfin-other/Items", "https://example.org/jellyfin/../private", "https://secret@example.org/jellyfin/Items"] {
            XCTAssertFalse(server.contains(try XCTUnwrap(URL(string: value))), value)
        }
        XCTAssertTrue(server.contains(try XCTUnwrap(URL(string: "https://example.org:443/jellyfin/Items"))))
    }

    func testNegotiatedURLKeepsQueryAndBasePath() throws {
        let server = try ServerAddress("https://example.org/jellyfin")
        let supplied = "/jellyfin/Videos/123/master.m3u8?api_key=abc&AudioStreamIndex=3"
        XCTAssertEqual(try server.streamURL(supplied).absoluteString, "https://example.org" + supplied)
        XCTAssertThrowsError(try server.streamURL("https://elsewhere.test/stream?api_key=abc"))
        XCTAssertThrowsError(try server.streamURL("//elsewhere.test/stream"))
    }

    func testRelativeNegotiatedURLResolvesUnderServerBasePath() throws {
        let server = try ServerAddress("https://example.org/jellyfin")
        XCTAssertEqual(try server.streamURL("Videos/123/master.m3u8").path, "/jellyfin/Videos/123/master.m3u8")
    }

    func testHardwareProfileDoesNotAdvertiseHEVCOrAV1DirectPlay() throws {
        let profile = PlaybackProfile.appleTVHD()
        let direct = try XCTUnwrap(profile["DirectPlayProfiles"] as? [[String: Any]])
        XCTAssertEqual(direct.first?["VideoCodec"] as? String, "h264")
        let transcode = try XCTUnwrap(profile["TranscodingProfiles"] as? [[String: Any]])
        XCTAssertEqual(transcode.first?["VideoCodec"] as? String, "h264")
        XCTAssertEqual(transcode.first?["Protocol"] as? String, "hls")
        let encoded = try JSONSerialization.data(withJSONObject: profile)
        XCTAssertFalse(encoded.isEmpty)
    }

    func testTimeRejectsInvalidDecoderPositionsAndDoesNotOverflow() {
        XCTAssertEqual(MediaTime.ticks(seconds: 12.5), 125_000_000)
        for invalid in [Double.nan, .infinity, -.infinity, -1] { XCTAssertEqual(MediaTime.ticks(seconds: invalid), 0) }
        XCTAssertGreaterThan(MediaTime.ticks(seconds: Double.greatestFiniteMagnitude), 0)
    }

    func testMinimalItemAndResumeDecoding() throws {
        let data = Data(#"{"Items":[{"Id":"film","Name":"Un film","UserData":{"PlaybackPositionTicks":125000000}}],"TotalRecordCount":1}"#.utf8)
        let page = try JSONDecoder().decode(ItemPage.self, from: data)
        XCTAssertEqual(page.Items.first?.resumeSeconds, 12.5)
        XCTAssertEqual(page.TotalRecordCount, 1)
    }

    func testPlaybackNegotiationFailureCanBeDecodedWithoutInventingASource() throws {
        let data = Data(#"{"ErrorCode":"NoCompatibleStream","MediaSources":[]}"#.utf8)
        let result = try JSONDecoder().decode(PlaybackInfo.self, from: data)
        XCTAssertEqual(result.ErrorCode, "NoCompatibleStream")
        XCTAssertTrue(result.MediaSources?.isEmpty == true)
    }

    func testDiagnosticsNeverExposeURLTokensOrAuthorizationHeaders() {
        let output = DiagnosticRedactor.redact("failed https://example.org/file?ApiKey=abc\nX-Emby-Token: xyz\nAuthorization=MediaBrowser Token=secret")
        for secret in ["abc", "xyz", "secret", "example.org"] { XCTAssertFalse(output.contains(secret)) }
        XCTAssertTrue(output.contains("masqu"))
    }

    func testDiagnosticsRetainUsefulNonSensitiveErrorCodes() {
        XCTAssertEqual(DiagnosticRedactor.redact("Video engine error (-13)"), "Video engine error (-13)")
    }
}
