import Foundation

/// Cached home row with a revision and a unique request token. Refreshes retain
/// the current row; only a successful current response can replace or empty it.
public struct HomeResumeState {
    public struct Request: Equatable, Sendable {
        public let id: UUID
        public let revision: Int
    }
    public private(set) var items: [MediaItem] = []
    public private(set) var error: String?
    public private(set) var request: Request?
    public private(set) var appliedRevision: Int?
    private var latestRevision = -1
    public init() {}

    public mutating func begin(revision: Int, force: Bool = false) -> Request? {
        guard revision >= latestRevision, request?.revision != revision else { return nil }
        guard force || appliedRevision != revision || error != nil else { return nil }
        latestRevision = revision
        let next = Request(id: UUID(), revision: revision)
        request = next
        error = nil
        return next
    }

    @discardableResult
    public mutating func complete(_ items: [MediaItem], for request: Request) -> Bool {
        guard self.request == request else { return false }
        var seen = Set<String>()
        self.items = items.filter { seen.insert($0.id).inserted }
        appliedRevision = request.revision
        self.request = nil
        error = nil
        return true
    }

    public mutating func fail(_ message: String, for request: Request) {
        guard self.request == request else { return }
        self.request = nil
        error = message
    }

    public mutating func cancel(_ request: Request) {
        guard self.request == request else { return }
        self.request = nil
    }
}
