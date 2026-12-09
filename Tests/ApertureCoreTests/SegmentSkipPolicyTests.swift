import XCTest
@testable import ApertureCore

final class SegmentSkipPolicyTests: XCTestCase {
    private let recap = MediaSegment(kind: .recap, start: 0, end: 4)!
    private let intro = MediaSegment(kind: .intro, start: 4, end: 8)!
    private let outro = MediaSegment(kind: .outro, start: 18, end: 20)!

    func testDefaultsKeepManualButtonAndHiddenSegmentsDoNothing() {
        var policy = SegmentSkipPolicy()
        var preferences = PlaybackPreferences()
        var result = policy.evaluate(segments: [recap], position: 2, duration: 20, preferences: preferences, canSkipAutomatically: true)
        XCTAssertEqual(result.button, recap)
        XCTAssertNil(result.automatic)
        preferences.recapSkip = .hidden
        result = policy.evaluate(segments: [recap], position: 2, duration: 20, preferences: preferences, canSkipAutomatically: true)
        XCTAssertNil(result.button)
        XCTAssertNil(result.automatic)
    }

    func testAutomaticSkipsOnceEvenWithStaleEventsOrBackwardsSeeking() {
        var policy = SegmentSkipPolicy()
        var preferences = PlaybackPreferences()
        preferences.introSkip = .automatic
        XCTAssertEqual(policy.evaluate(segments: [intro], position: 5, duration: 20, preferences: preferences, canSkipAutomatically: true).automatic, intro)
        XCTAssertNil(policy.evaluate(segments: [intro], position: 5, duration: 20, preferences: preferences, canSkipAutomatically: true).automatic)
        _ = policy.evaluate(segments: [intro], position: 12, duration: 20, preferences: preferences, canSkipAutomatically: true)
        XCTAssertNil(policy.evaluate(segments: [intro], position: 4, duration: 20, preferences: preferences, canSkipAutomatically: true).automatic)
        var nextMedia = SegmentSkipPolicy()
        XCTAssertEqual(nextMedia.evaluate(segments: [intro], position: 4, duration: 20, preferences: preferences, canSkipAutomatically: true).automatic, intro)
    }

    func testPauseLoadingAndInvalidDurationCannotConsumeAutomaticSkip() {
        var policy = SegmentSkipPolicy()
        var preferences = PlaybackPreferences()
        preferences.recapSkip = .automatic
        XCTAssertNil(policy.evaluate(segments: [recap], position: 1, duration: 20, preferences: preferences, canSkipAutomatically: false).automatic)
        for duration in [0, 3, Double.nan] {
            XCTAssertNil(policy.evaluate(segments: [recap], position: 1, duration: duration, preferences: preferences, canSkipAutomatically: true).automatic)
        }
        XCTAssertEqual(policy.evaluate(segments: [recap], position: 1, duration: 20, preferences: preferences, canSkipAutomatically: true).automatic, recap)
        XCTAssertNil(policy.evaluate(segments: [recap], position: 4, duration: 20, preferences: preferences, canSkipAutomatically: true).button)
    }

    func testTypesRemainIndependentAndHiddenOverlapDoesNotMaskIntro() {
        var policy = SegmentSkipPolicy()
        var preferences = PlaybackPreferences()
        preferences.recapSkip = .hidden
        preferences.introSkip = .automatic
        preferences.outroSkip = .button
        let overlappingRecap = MediaSegment(kind: .recap, start: 0, end: 7)!
        XCTAssertEqual(policy.evaluate(segments: [overlappingRecap, intro, outro], position: 5, duration: 20, preferences: preferences, canSkipAutomatically: true).automatic, intro)
        XCTAssertEqual(policy.evaluate(segments: [outro], position: 19, duration: 20, preferences: preferences, canSkipAutomatically: true).button, outro)
        XCTAssertFalse(preferences.autoplayNextEpisode)
    }
}
