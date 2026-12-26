import ApertureCore
import SwiftUI

@MainActor
final class AppModel: ObservableObject {
    @Published private(set) var client: JellyfinClient?
    @Published private(set) var isRestoring = true
    @Published var preferences = PlaybackPreferences() {
        didSet {
            if let session { PlaybackPreferenceStore.save(preferences, server: session.server, userID: session.user.Id) }
        }
    }
    @Published var error: String?
    private(set) var session: JellyfinSession?

    var deviceID: String {
        if let value = UserDefaults.standard.string(forKey: "deviceID") { return value }
        let value = UUID().uuidString
        UserDefaults.standard.set(value, forKey: "deviceID")
        return value
    }

    func restore() async {
        defer { isRestoring = false }
        do {
            guard let saved = try SessionVault.load() else { return }
            let candidate = JellyfinClient(session: saved)
            // Keep the saved credential on transient network failures. Signing in again
            // must only be necessary when Jellyfin actually refuses authentication.
            do { try await candidate.validate() }
            catch ApertureError.unauthorized { try SessionVault.remove(); throw ApertureError.unauthorized }
            catch { self.error = "Le serveur est momentanément inaccessible. Vous pouvez réessayer depuis l’accueil." }
            session = saved
            preferences = PlaybackPreferenceStore.load(server: saved.server, userID: saved.user.Id)
            client = candidate
        } catch { self.error = Self.message(error) }
    }

    func login(server: String, username: String, password: String) async throws {
        let address = try ServerAddress(server)
        let result = try await JellyfinClient.authenticate(server: address, username: username, password: password, deviceID: deviceID)
        try acceptSession(result)
    }

    func acceptSession(_ result: JellyfinSession) throws {
        try SessionVault.save(result)
        session = result
        preferences = PlaybackPreferenceStore.load(server: result.server, userID: result.user.Id)
        client = JellyfinClient(session: result)
        error = nil
    }

    func logout() async {
        do { try SessionVault.remove() }
        catch { self.error = Self.message(error); return }
        if let client { await client.close() }
        client = nil
        session = nil
        preferences = PlaybackPreferences()
        ArtworkCache.shared.clear()
    }

    static func message(_ error: Error) -> String {
        if let known = error as? LocalizedError, let message = known.errorDescription { return message }
        if error is URLError { return "Impossible de joindre le serveur. Vérifiez son adresse et votre connexion réseau." }
        return "Une erreur est survenue. Veuillez réessayer."
    }
}

// Inspect the login UI on a simulator without logging out or touching its saved session.
enum LoginPreview {
    static var enabled: Bool {
        #if DEBUG && targetEnvironment(simulator)
        ProcessInfo.processInfo.arguments.contains("--preview-login")
        #else
        false
        #endif
    }
}
