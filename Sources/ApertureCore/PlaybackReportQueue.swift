import Foundation

public struct PlaybackReport: Sendable {
    public enum Kind: String, Sendable { case start = "", progress = "/Progress", stop = "/Stopped" }
    public let kind: Kind
    public let seconds: Double
    public let paused: Bool
    public init(_ kind: Kind, seconds: Double, paused: Bool) { self.kind = kind; self.seconds = seconds; self.paused = paused }
}

/// Keeps only the latest waiting progression while preserving Start/Stop order.
/// Network failures never prevent the next report or final teardown from running.
public actor PlaybackReportQueue {
    private let send: @Sendable (PlaybackReport) async throws -> Void
    private var waiting: [PlaybackReport] = []
    private var processing = false
    private var closed = false
    private var idleWaiters: [CheckedContinuation<Void, Never>] = []

    public init(send: @escaping @Sendable (PlaybackReport) async throws -> Void) { self.send = send }

    public func enqueue(_ report: PlaybackReport) {
        guard !closed else { return }
        if report.kind == .progress, let index = waiting.lastIndex(where: { $0.kind == .progress }) {
            waiting[index] = report
        } else { waiting.append(report) }
        if report.kind == .stop { closed = true }
        guard !processing else { return }
        processing = true
        Task { await process() }
    }

    public func waitUntilIdle() async {
        guard processing else { return }
        await withCheckedContinuation { idleWaiters.append($0) }
    }

    private func process() async {
        while !waiting.isEmpty {
            let report = waiting.removeFirst()
            do { try await send(report) } catch { /* The sender records a safe diagnostic. */ }
        }
        processing = false
        let waiters = idleWaiters
        idleWaiters.removeAll()
        waiters.forEach { $0.resume() }
    }
}
