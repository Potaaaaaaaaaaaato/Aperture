import ApertureCore
import SwiftUI

@MainActor
final class SeriesEpisodesModel: ObservableObject {
    @Published private(set) var list = SeriesEpisodeList()
    @Published private(set) var loadingSeasons = false
    @Published private(set) var loadingEpisodes = false
    @Published private(set) var seasonsError: String?
    @Published private(set) var episodesError: String?

    func loadSeasons(client: JellyfinClient, seriesID: String) async {
        guard !list.ready, !loadingSeasons else { return }
        loadingSeasons = true
        seasonsError = nil
        defer { loadingSeasons = false }
        do {
            let seasons = try await client.seasons(seriesID: seriesID)
            try Task.checkCancellation()
            list.configure(seasons: seasons)
        } catch { if !Task.isCancelled { seasonsError = AppModel.message(error) } }
    }

    func select(_ seasonID: String?) {
        guard list.select(seasonID) else { return }
        loadingEpisodes = false
        episodesError = nil
    }

    func loadPage(client: JellyfinClient, seriesID: String, retry: Bool = false) async {
        guard list.ready, !loadingEpisodes, list.pagination.hasMore, episodesError == nil || retry else { return }
        let request = list.request
        loadingEpisodes = true
        episodesError = nil
        defer { if list.request.generation == request.generation { loadingEpisodes = false } }
        do {
            let page = try await client.episodes(seriesID: seriesID, seasonID: request.seasonID, start: request.start)
            try Task.checkCancellation()
            list.append(page, for: request)
        } catch {
            if !Task.isCancelled, list.request.generation == request.generation {
                episodesError = AppModel.message(error)
            }
        }
    }
}
