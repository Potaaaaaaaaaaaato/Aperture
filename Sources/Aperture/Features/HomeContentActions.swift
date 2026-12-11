import ApertureCore
import SwiftUI

/// Scoped to the signed-in interface. Hidden cards affect only this app's home.
@MainActor
final class HomeContentActions: ObservableObject {
    @Published private(set) var hidden = Set<String>()
    @Published private(set) var saving = Set<String>()
    @Published private(set) var played: [String: Bool] = [:]
    @Published private(set) var error: String?
    private var storageKey: String?

    func configure(session: JellyfinSession) {
        let identity = session.server.url.absoluteString + "\n" + session.user.Id
        let key = "home.hidden.v1." + Data(identity.utf8).base64EncodedString()
        guard storageKey != key else { return }
        storageKey = key
        hidden = Set(UserDefaults.standard.stringArray(forKey: key) ?? [])
    }

    func hide(_ item: MediaItem) {
        guard let storageKey else { return }
        hidden.insert(item.id)
        UserDefaults.standard.set(Array(hidden).sorted(), forKey: storageKey)
    }

    func restoreHidden() {
        guard let storageKey else { return }
        hidden = []
        UserDefaults.standard.removeObject(forKey: storageKey)
    }

    func isPlayed(_ item: MediaItem) -> Bool { played[item.id] ?? item.UserData?.Played ?? false }

    func togglePlayed(_ item: MediaItem, client: JellyfinClient, updates: PlaybackUpdatesModel) async {
        guard saving.insert(item.id).inserted else { return }
        defer { saving.remove(item.id) }
        error = nil
        do {
            played[item.id] = try await client.setPlayed(itemID: item.id, played: !isPlayed(item))
            updates.userDataChanged()
        } catch { self.error = "L’état de lecture n’a pas pu être enregistré. " + AppModel.message(error) }
    }

    func toggleFavorite(_ item: MediaItem, client: JellyfinClient, favorites: FavoritesModel) async {
        error = nil
        do { try await favorites.toggle(item, client: client) }
        catch { self.error = "Le favori n’a pas pu être enregistré. " + AppModel.message(error) }
    }
}
