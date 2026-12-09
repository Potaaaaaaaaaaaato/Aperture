import Foundation

/// Pagination scoped to a series view and a season selection. A request records
/// both generation and offset so late or duplicate responses cannot contaminate it.
public struct SeriesEpisodeList {
    public struct Request: Hashable, Sendable {
        public let generation: UUID
        public let seasonID: String?
        public let start: Int
    }
    public private(set) var seasons: [MediaItem] = []
    public private(set) var selectedSeasonID: String?
    public private(set) var pagination = CataloguePagination()
    public private(set) var ready = false
    private var generation = UUID()

    public init() {}
    public var request: Request { Request(generation: generation, seasonID: selectedSeasonID, start: pagination.nextStart) }
    public var selectedSeasonTitle: String {
        seasons.first { $0.id == selectedSeasonID }?.seasonTitle ?? "Toutes les saisons"
    }

    public mutating func configure(seasons: [MediaItem]) {
        var seen = Set<String>()
        self.seasons = seasons.filter { seen.insert($0.id).inserted }
            .sorted { ($0.IndexNumber ?? Int.max) < ($1.IndexNumber ?? Int.max) }
        selectedSeasonID = self.seasons.first { ($0.IndexNumber ?? 0) > 0 }?.id ?? self.seasons.first?.id
        ready = true
        reset()
    }

    @discardableResult
    public mutating func select(_ seasonID: String?) -> Bool {
        guard ready, seasonID != selectedSeasonID,
              seasonID == nil || seasons.contains(where: { $0.id == seasonID }) else { return false }
        selectedSeasonID = seasonID
        reset()
        return true
    }

    @discardableResult
    public mutating func append(_ page: ItemPage, for request: Request) -> Bool {
        guard ready, request == self.request, pagination.hasMore else { return false }
        pagination.append(page)
        return true
    }

    private mutating func reset() {
        generation = UUID()
        pagination = CataloguePagination()
    }
}
