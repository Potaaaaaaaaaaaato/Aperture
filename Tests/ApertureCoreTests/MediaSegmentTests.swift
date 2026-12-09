import XCTest
@testable import ApertureCore

final class MediaSegmentTests: XCTestCase {
    func testBoundariesAndAdjacentSegments() throws {
        let recap = try XCTUnwrap(MediaSegment(kind: .recap, start: 0, end: 20))
        let intro = try XCTUnwrap(MediaSegment(kind: .intro, start: 20, end: 65))
        let segments = [intro, recap]
        XCTAssertEqual(MediaSegment.active(in: segments, at: 0, duration: 100), recap)
        XCTAssertEqual(MediaSegment.active(in: segments, at: 19.9, duration: 100), recap)
        XCTAssertEqual(MediaSegment.active(in: segments, at: 20, duration: 100), intro)
        XCTAssertNil(MediaSegment.active(in: segments, at: 65, duration: 100))
        // Rewinding restores the corresponding prompt; the end is never inclusive.
        XCTAssertEqual(MediaSegment.active(in: segments, at: 5, duration: 100), recap)
    }

    func testMalformedRangesAndUnknownDurationCannotOfferASkip() throws {
        XCTAssertNil(MediaSegment(kind: .intro, start: -1, end: 10))
        XCTAssertNil(MediaSegment(kind: .intro, start: 10, end: 10))
        XCTAssertNil(MediaSegment(kind: .intro, start: .nan, end: 10))
        XCTAssertNil(MediaSegment(kind: .intro, start: 0, end: .infinity))
        let segment = try XCTUnwrap(MediaSegment(kind: .outro, start: 90, end: 110))
        XCTAssertNil(MediaSegment.active(in: [segment], at: 95, duration: 100))
        XCTAssertNil(MediaSegment.active(in: [segment], at: 95, duration: 0))
        XCTAssertNil(MediaSegment.active(in: [segment], at: .nan, duration: 120))
    }

    func testOverlappingRecapWinsWithoutDependingOnServerOrder() throws {
        let intro = try XCTUnwrap(MediaSegment(kind: .intro, start: 0, end: 80))
        let recap = try XCTUnwrap(MediaSegment(kind: .recap, start: 0, end: 25))
        for segments in [[intro, recap], [recap, intro]] {
            XCTAssertEqual(MediaSegment.active(in: segments, at: 5, duration: 100), recap)
        }
    }
}
