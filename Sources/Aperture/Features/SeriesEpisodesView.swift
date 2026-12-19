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

struct SeriesEpisodesView: View {
    let seriesID: String
    let client: JellyfinClient
    let play: (MediaItem) -> Void
    @StateObject private var model = SeriesEpisodesModel()
    @State private var retryTask: Task<Void, Never>?
    @State private var openingTask: Task<Void, Never>?
    @State private var openingEpisodeID: String?
    @State private var openingError: String?
    @FocusState private var seasonFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 26) {
            HStack {
                Text("Épisodes").font(.title2.bold())
                Spacer()
                if model.list.ready, !model.list.seasons.isEmpty {
                    Menu {
                        Button { model.select(nil) } label: {
                            Label("Toutes les saisons", systemImage: model.list.selectedSeasonID == nil ? "checkmark" : "list.bullet")
                        }
                        ForEach(model.list.seasons) { season in
                            Button { model.select(season.id) } label: {
                                if model.list.selectedSeasonID == season.id {
                                    Label(season.seasonTitle, systemImage: "checkmark")
                                } else { Text(season.seasonTitle) }
                            }
                        }
                    } label: {
                        HStack {
                            Text(model.list.selectedSeasonTitle)
                            Image(systemName: "chevron.down").font(.callout)
                        }
                        .foregroundColor(seasonFocused ? .black : Color.primary)
                    }
                    .focused($seasonFocused)
                    .accessibilityLabel("Saison")
                    .accessibilityValue(model.list.selectedSeasonTitle)
                }
            }
            .frame(maxWidth: .infinity)
            .focusSection()

            if model.loadingSeasons { ProgressView("Chargement des saisons…") }
            if let error = model.seasonsError {
                Text(error).font(.callout).foregroundStyle(.secondary)
                Button("Réessayer les saisons") {
                    retryTask = Task { await model.loadSeasons(client: client, seriesID: seriesID) }
                }
            }
            if let error = openingError { Text(error).font(.callout).foregroundStyle(.secondary) }

            LazyVStack(alignment: .leading, spacing: 20) {
                ForEach(model.list.pagination.items) { episode in
                    EpisodeRow(episode: episode, showSeason: model.list.selectedSeasonID == nil,
                               opening: openingEpisodeID == episode.id) { open(episode) }
                        .disabled(openingEpisodeID != nil && openingEpisodeID != episode.id)
                }
                if model.list.ready {
                    if let error = model.episodesError {
                        Text(error).font(.callout).foregroundStyle(.secondary)
                        Button("Réessayer les épisodes") {
                            retryTask = Task { await model.loadPage(client: client, seriesID: seriesID, retry: true) }
                        }
                    } else if model.list.pagination.hasMore {
                        ProgressView("Chargement des épisodes…")
                            .frame(maxWidth: .infinity, minHeight: 65)
                            .task(id: model.list.request) { await model.loadPage(client: client, seriesID: seriesID) }
                    } else if model.list.pagination.items.isEmpty {
                        Text("Aucun épisode disponible pour cette sélection.").foregroundStyle(.secondary)
                    }
                }
            }
        }
        .task { await model.loadSeasons(client: client, seriesID: seriesID) }
        .onDisappear { retryTask?.cancel(); openingTask?.cancel() }
    }

    private func open(_ episode: MediaItem) {
        guard openingEpisodeID == nil else { return }
        openingEpisodeID = episode.id
        openingError = nil
        openingTask = Task { @MainActor in
            defer { openingEpisodeID = nil }
            do {
                // The list remains in place after playback. Refresh only the chosen
                // episode so Replay/Resume uses current Jellyfin progression.
                let current = try await client.item(episode.id)
                try Task.checkCancellation()
                play(current)
            } catch { if !Task.isCancelled { openingError = AppModel.message(error) } }
        }
    }
}

private struct EpisodeRow: View {
    let episode: MediaItem
    let showSeason: Bool
    let opening: Bool
    let action: () -> Void
    @FocusState private var focused: Bool

    var body: some View {
        Button(action: action) {
            HStack(spacing: 20) {
                Image(systemName: "play.fill")
                VStack(alignment: .leading, spacing: 6) {
                    Text(episode.episodeTitle)
                    if showSeason, let season = episode.ParentIndexNumber {
                        Text(season == 0 ? "Épisodes spéciaux" : "Saison \(season)")
                            .font(.callout).opacity(0.65)
                    }
                }
                Spacer()
                if opening { ProgressView() }
                if let ticks = episode.RunTimeTicks, ticks > 0 {
                    Text("\(ticks / 600_000_000) min").font(.callout).opacity(0.65)
                }
            }
            .foregroundColor(focused ? .black : Color.primary)
            .frame(maxWidth: .infinity, alignment: .leading).padding(10)
        }
        .focused($focused)
    }
}
