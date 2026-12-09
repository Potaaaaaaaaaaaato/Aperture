import Foundation

public struct EpisodeNeighbors: Sendable {
    public let previous: MediaItem?
    public let next: MediaItem?

    /// Jellyfin returns previous/current/next, including the current episode at either edge.
    public init(currentID: String, seriesID: String, items: [MediaItem]) {
        var seen = Set<String>()
        let episodes = items.filter {
            $0.Type == "Episode" && ($0.SeriesId == nil || $0.SeriesId == seriesID) && seen.insert($0.id).inserted
        }
        guard let index = episodes.firstIndex(where: { $0.id == currentID }) else {
            previous = nil; next = nil; return
        }
        previous = index > 0 ? episodes[index - 1] : nil
        next = index + 1 < episodes.count ? episodes[index + 1] : nil
    }
}
