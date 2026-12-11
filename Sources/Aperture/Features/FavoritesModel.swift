import ApertureCore
import SwiftUI

/// Shared only for the lifetime of the signed-in interface, never across accounts.
@MainActor
final class FavoritesModel: ObservableObject {
    @Published private(set) var revision = 0
    @Published private(set) var saving = Set<String>()
    @Published private var confirmed: [String: Bool] = [:]

    func contains(_ item: MediaItem) -> Bool { confirmed[item.id] ?? item.isFavorite }

    func reconcile(_ item: MediaItem, requestedAt revision: Int) {
        // A detail response started before a mutation must not overwrite its confirmation.
        guard revision == self.revision, !saving.contains(item.id) else { return }
        let previous = confirmed[item.id]
        confirmed[item.id] = item.isFavorite
        if let previous, previous != item.isFavorite { self.revision += 1 }
    }

    func toggle(_ item: MediaItem, client: JellyfinClient) async throws {
        guard saving.insert(item.id).inserted else { return }
        defer { saving.remove(item.id) }
        let desired = !contains(item)
        let result = try await client.setFavorite(itemID: item.id, favorite: desired)
        // A failed request never changes the heart or invalidates the favourites catalogue.
        confirmed[item.id] = result
        revision += 1
    }
}
