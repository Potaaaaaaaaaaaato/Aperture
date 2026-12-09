import XCTest
@testable import ApertureCore

private actor ReportRecorder {
    private(set) var reports: [PlaybackReport] = []
    func record(_ report: PlaybackReport) { reports.append(report) }
}

private actor ReportGate {
    private var continuation: CheckedContinuation<Void, Never>?
    private var opened = false
    func wait() async {
        guard !opened else { return }
        await withCheckedContinuation { continuation = $0 }
    }
    func open() { opened = true; continuation?.resume(); continuation = nil }
}

final class PlaybackReportQueueTests: XCTestCase {
    func testSlowServerCoalescesProgressAndNeverSendsAfterStop() async {
        let recorder = ReportRecorder()
        let gate = ReportGate()
        let started = expectation(description: "Start reached sender")
        let queue = PlaybackReportQueue { report in
            if report.kind == .start { started.fulfill(); await gate.wait() }
            await recorder.record(report)
        }
        await queue.enqueue(PlaybackReport(.start, seconds: 0, paused: false))
        await fulfillment(of: [started], timeout: 2)
        await queue.enqueue(PlaybackReport(.progress, seconds: 10, paused: false))
        await queue.enqueue(PlaybackReport(.progress, seconds: 25, paused: true))
        await queue.enqueue(PlaybackReport(.stop, seconds: 26, paused: true))
        await queue.enqueue(PlaybackReport(.progress, seconds: 99, paused: false))
        await gate.open()
        await queue.waitUntilIdle()
        let reports = await recorder.reports
        XCTAssertEqual(reports.map(\.kind), [.start, .progress, .stop])
        XCTAssertEqual(reports.map(\.seconds), [0, 25, 26])
        XCTAssertTrue(reports[1].paused)
    }

    func testFailedStartDoesNotSuppressStop() async {
        let recorder = ReportRecorder()
        let queue = PlaybackReportQueue { report in
            if report.kind == .start { throw URLError(.timedOut) }
            await recorder.record(report)
        }
        await queue.enqueue(PlaybackReport(.start, seconds: 12, paused: false))
        await queue.enqueue(PlaybackReport(.stop, seconds: 20, paused: true))
        await queue.waitUntilIdle()
        let reports = await recorder.reports
        XCTAssertEqual(reports.map(\.kind), [.stop])
        XCTAssertEqual(reports.first?.seconds, 20)
    }
}
