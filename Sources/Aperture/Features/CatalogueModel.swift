import ApertureCore
import SwiftUI

@MainActor
final class CatalogueModel: ObservableObject {
    @Published private(set) var pagination = CataloguePagination()
    @Published private(set) var resumeState = HomeResumeState()
    @Published private(set) var genres: [MediaItem] = []
    @Published private(set) var busy = false
    @Published private(set) var error: String?
    @Published private(set) var genresError: String?
    private var generation = UUID()
    private var loadedQuery: Query?
    private var genresLoaded = false

    struct Query: Equatable { let types: String; let genreID: String?; let home: Bool; var favoritesOnly = false }

    var items: [MediaItem] { pagination.items }
    var resume: [MediaItem] { resumeState.items }

    func loadInitial(client: JellyfinClient, query: Query, retry: Bool = false) async {
        if !retry, loadedQuery == query { return }
        generation = UUID()
        let request = generation
        pagination = CataloguePagination()
        busy = true
        error = nil
        loadedQuery = nil
        defer { if generation == request { busy = false } }
        do {
            let page = try await client.items(types: query.types, genreID: query.genreID, favoritesOnly: query.favoritesOnly)
            try Task.checkCancellation()
            guard generation == request else { return }
            pagination.append(page)
            loadedQuery = query

        } catch { if !Task.isCancelled, generation == request { self.error = AppModel.message(error) } }
    }

    func refreshResume(client: JellyfinClient, revision: Int, force: Bool = false) async {
        guard !Task.isCancelled, let request = resumeState.begin(revision: revision, force: force) else { return }
        do {
            let items = try await client.resume()
            try Task.checkCancellation()
            resumeState.complete(items, for: request)
        } catch {
            if Task.isCancelled { resumeState.cancel(request) }
            else { resumeState.fail("La rangée Reprendre n’a pas pu être actualisée. " + AppModel.message(error), for: request) }
        }
    }

    func loadMore(client: JellyfinClient, query: Query, retry: Bool = false) async {
        guard !query.home, !busy, loadedQuery == query, pagination.hasMore, error == nil || retry else { return }
        let request = generation
        busy = true
        error = nil
        defer { if generation == request { busy = false } }
        do {
            let page = try await client.items(types: query.types, start: pagination.nextStart, genreID: query.genreID, favoritesOnly: query.favoritesOnly)
            try Task.checkCancellation()
            guard generation == request else { return }
            pagination.append(page)
        } catch { if !Task.isCancelled, generation == request { self.error = AppModel.message(error) } }
    }

    func loadGenres(client: JellyfinClient, types: String) async {
        guard !genresLoaded else { return }
        genresError = nil
        do {
            let result = try await client.genres(types: types)
            try Task.checkCancellation()
            genres = result
            genresLoaded = true
        } catch { if !Task.isCancelled { genresError = AppModel.message(error) } }
    }
}
