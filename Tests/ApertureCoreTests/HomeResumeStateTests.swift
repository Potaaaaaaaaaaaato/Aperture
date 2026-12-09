import XCTest
@testable import ApertureCore

final class HomeResumeStateTests: XCTestCase {
    private func items(_ ids: [String], seconds: Int = 0) throws -> [MediaItem] {
        let object: [String:Any] = ["Items":ids.map { ["Id":$0,"Name":$0,"UserData":["PlaybackPositionTicks":seconds*10_000_000]] as [String:Any] }]
        return try JSONDecoder().decode(ItemPage.self, from: JSONSerialization.data(withJSONObject: object)).Items
    }

    func testInitialLoadAndPlaybackRefreshKeepCacheUntilServerReply() throws {
        var state = HomeResumeState()
        let initial = try XCTUnwrap(state.begin(revision: 0))
        XCTAssertTrue(state.complete(try items(["old","played"], seconds: 20), for: initial))
        let refresh = try XCTUnwrap(state.begin(revision: 1))
        XCTAssertEqual(state.items.map(\.id), ["old","played"], "Never blank the home row while refreshing")
        XCTAssertTrue(state.complete(try items(["played","old"], seconds: 45), for: refresh))
        XCTAssertEqual(state.items.map(\.id), ["played","old"])
        XCTAssertEqual(state.items.first?.resumeSeconds, 45)
        XCTAssertEqual(state.appliedRevision, 1)
    }

    func testFinishedMediaDisappearsAndSuccessfulEmptyListRemovesRow() throws {
        var state = HomeResumeState()
        let initial = try XCTUnwrap(state.begin(revision: 0))
        state.complete(try items(["finished","other"]), for: initial)
        let next = try XCTUnwrap(state.begin(revision: 1))
        state.complete(try items(["other"]), for: next)
        XCTAssertEqual(state.items.map(\.id), ["other"])
        let last = try XCTUnwrap(state.begin(revision: 2))
        state.complete([], for: last)
        XCTAssertTrue(state.items.isEmpty)
        XCTAssertEqual(state.appliedRevision, 2)
    }

    func testRapidEpisodeChangesCannotApplyOldResponsesOrErrors() throws {
        var state = HomeResumeState()
        let old = try XCTUnwrap(state.begin(revision: 1))
        let latest = try XCTUnwrap(state.begin(revision: 3))
        XCTAssertFalse(state.complete(try items(["old"]), for: old))
        state.fail("stale failure", for: old)
        state.cancel(old)
        XCTAssertNil(state.error)
        XCTAssertEqual(state.request, latest)
        XCTAssertNil(state.begin(revision: 2))
        XCTAssertTrue(state.complete(try items(["latest"]), for: latest))
        XCTAssertFalse(state.complete(try items(["old"]), for: old))
        XCTAssertEqual(state.items.map(\.id), ["latest"])
    }

    func testRepeatedAppearancesCoalesceAndDoNotReloadAlreadyCurrentRevision() throws {
        var state = HomeResumeState()
        let initial = try XCTUnwrap(state.begin(revision: 0))
        XCTAssertNil(state.begin(revision: 0))
        XCTAssertNil(state.begin(revision: 0, force: true))
        state.complete([], for: initial)
        XCTAssertNil(state.begin(revision: 0))
        XCTAssertNotNil(state.begin(revision: 4), "Returning after several episodes should request only the latest revision")
        XCTAssertNil(state.begin(revision: 4))
    }

    func testFailureKeepsCachedItemsAndRetryCanApplySameRevision() throws {
        var state = HomeResumeState()
        let initial = try XCTUnwrap(state.begin(revision: 0))
        state.complete(try items(["cached"]), for: initial)
        let refresh = try XCTUnwrap(state.begin(revision: 1))
        state.fail("Network unavailable", for: refresh)
        XCTAssertEqual(state.items.map(\.id), ["cached"])
        XCTAssertEqual(state.appliedRevision, 0)
        XCTAssertNotNil(state.error)
        let retry = try XCTUnwrap(state.begin(revision: 1))
        XCTAssertNil(state.error)
        state.complete(try items(["updated"]), for: retry)
        XCTAssertEqual(state.items.map(\.id), ["updated"])
        XCTAssertNil(state.error)
    }

    func testCancellationDoesNotMarkDataCurrentAndFreshAccountHasNoOldRows() throws {
        var state = HomeResumeState()
        let request = try XCTUnwrap(state.begin(revision: 0))
        state.cancel(request)
        XCTAssertNil(state.appliedRevision)
        XCTAssertNotNil(state.begin(revision: 0))
        XCTAssertFalse(state.complete(try items(["cancelled"]), for: request))
        let accountTwo = HomeResumeState()
        XCTAssertTrue(accountTwo.items.isEmpty)
        XCTAssertNil(accountTwo.appliedRevision)
        XCTAssertNil(accountTwo.error)
    }
}
