import XCTest
@testable import ApertureCore

final class PlaybackPreferencesTests: XCTestCase {
    func testEarlierPreferencesMigrateWithoutLosingExistingChoices() throws {
        let data = Data(#"{"audioLanguage":"fr","subtitleLanguage":"en","subtitleMode":"forced","subtitleSize":"large","autoplayNextEpisode":true}"#.utf8)
        let preferences = try JSONDecoder().decode(PlaybackPreferences.self, from: data)
        XCTAssertEqual(preferences.audioLanguage, "fr")
        XCTAssertEqual(preferences.subtitleMode, .forced)
        XCTAssertEqual(preferences.subtitleSize, .large)
        XCTAssertTrue(preferences.autoplayNextEpisode)
        XCTAssertTrue(preferences.autoZoomFourByThree)
        XCTAssertEqual(preferences.recapSkip, .button)
        XCTAssertEqual(preferences.introSkip, .button)
        XCTAssertEqual(preferences.outroSkip, .button)
        XCTAssertEqual(preferences.quality, .standard)
        XCTAssertFalse(preferences.showDiagnostics)
        XCTAssertEqual(try JSONDecoder().decode(PlaybackPreferences.self, from: JSONEncoder().encode(preferences)), preferences)
    }

    func testAutoZoomDefaultsMigrationAndOptOut() throws {
        XCTAssertTrue(PlaybackPreferences().autoZoomFourByThree)
        var preferences = PlaybackPreferences()
        preferences.autoZoomFourByThree = false
        XCTAssertFalse(try JSONDecoder().decode(PlaybackPreferences.self, from: JSONEncoder().encode(preferences)).autoZoomFourByThree)
        XCTAssertTrue(PlaybackPreferences.isFourByThree(displayAspect: 4.0 / 3.0))
        XCTAssertTrue(PlaybackPreferences.isFourByThree(displayAspect: 1.333))
        for aspect in [0, -1, Double.nan, Double.infinity, 16.0 / 9.0, 1.25, 1.5, 2.35] {
            XCTAssertFalse(PlaybackPreferences.isFourByThree(displayAspect: aspect))
        }
    }

    private func source() throws -> MediaSource {
        try JSONDecoder().decode(MediaSource.self, from: Data(#"""
        {"DefaultAudioStreamIndex":5,"DefaultSubtitleStreamIndex":12,"MediaStreams":[
        {"Index":2,"Type":"Audio","Language":"eng"},
        {"Index":5,"Type":"Audio","Language":"fra"},
        {"Index":8,"Type":"Subtitle","Language":"eng","IsForced":false},
        {"Index":10,"Type":"Subtitle","Language":"fre","IsForced":true},
        {"Index":12,"Type":"Subtitle","Language":"fra","IsForced":false},
        {"Index":15,"Type":"Subtitle","Language":"jpn","IsExternal":true,"Codec":"pgs"}]}
        """#.utf8))
    }

    func testDefaultsKeepJellyfinTracksAndManualEpisodeBehavior() throws {
        let preferences = PlaybackPreferences()
        XCTAssertEqual(preferences.audioIndex(in: try source()), 5)
        XCTAssertEqual(preferences.subtitleIndex(in: try source()), 12)
        XCTAssertFalse(preferences.autoplayNextEpisode)
        var inherited = preferences
        inherited.subtitleLanguage = "en"
        XCTAssertEqual(inherited.subtitleIndex(in: try source()), 12, "Account mode must preserve the account selection")
        XCTAssertEqual(preferences.subtitleSize.scale, 1)
    }

    func testAudioUsesLanguageAliasesAndFallsBackWithoutInventingAnIndex() throws {
        var preferences = PlaybackPreferences()
        preferences.audioLanguage = "en"
        XCTAssertEqual(preferences.audioIndex(in: try source()), 2)
        preferences.audioLanguage = "fr-FR"
        XCTAssertEqual(preferences.audioIndex(in: try source()), 5)
        preferences.audioLanguage = "de"
        XCTAssertEqual(preferences.audioIndex(in: try source()), 5)
    }

    func testForcedOffAndEnabledModesNeverSelectAnUnrelatedLanguage() throws {
        var preferences = PlaybackPreferences()
        preferences.subtitleMode = .forced
        preferences.subtitleLanguage = "fr"
        XCTAssertEqual(preferences.subtitleIndex(in: try source()), 10)
        preferences.subtitleLanguage = "en"
        XCTAssertEqual(preferences.subtitleIndex(in: try source()), -1)
        preferences.subtitleMode = .on
        XCTAssertEqual(preferences.subtitleIndex(in: try source()), 8)
        preferences.subtitleLanguage = "de"
        XCTAssertEqual(preferences.subtitleIndex(in: try source()), -1)
        preferences.subtitleLanguage = "ja"
        XCTAssertEqual(preferences.subtitleIndex(in: try source()), -1, "Unsupported external bitmap must not be chosen")
        preferences.subtitleMode = .off
        preferences.subtitleLanguage = "fr"
        XCTAssertEqual(preferences.subtitleIndex(in: try source()), -1)
    }

    func testLocalSubtitleModeInheritsLanguageWithoutEnablingAnArbitraryTrack() throws {
        var preferences = PlaybackPreferences()
        preferences.subtitleMode = .forced
        XCTAssertEqual(preferences.subtitleIndex(in: try source()), 10)
        let unknown = try JSONDecoder().decode(MediaSource.self, from: Data(#"{"MediaStreams":[{"Index":6,"Type":"Subtitle","Language":"fra"}]}"#.utf8))
        preferences.subtitleMode = .on
        XCTAssertEqual(preferences.subtitleIndex(in: unknown), -1)
    }

    func testPersistenceIsIsolatedByUserServerAndBasePath() throws {
        let suite = "ApertureTests." + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let server = try ServerAddress("https://example.org/jellyfin")
        var preferences = PlaybackPreferences()
        preferences.audioLanguage = "fr"
        preferences.autoplayNextEpisode = true
        preferences.subtitleSize = .large
        preferences.introSkip = .automatic
        preferences.outroSkip = .hidden
        preferences.quality = .economical
        preferences.showDiagnostics = true
        PlaybackPreferenceStore.save(preferences, server: server, userID: "one", defaults: defaults)
        XCTAssertEqual(PlaybackPreferenceStore.load(server: server, userID: "one", defaults: defaults), preferences)
        XCTAssertEqual(PlaybackPreferenceStore.load(server: server, userID: "two", defaults: defaults), PlaybackPreferences())
        XCTAssertEqual(PlaybackPreferenceStore.load(server: try ServerAddress("https://other.example.org/jellyfin"), userID: "one", defaults: defaults), PlaybackPreferences())
        XCTAssertEqual(PlaybackPreferenceStore.load(server: try ServerAddress("https://example.org/other"), userID: "one", defaults: defaults), PlaybackPreferences())
    }
}
