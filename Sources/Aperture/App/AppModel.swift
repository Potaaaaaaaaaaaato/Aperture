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

@MainActor
final class LocalDiscoveryModel: ObservableObject {
    @Published var servers: [DiscoveredServer] = []
    @Published var searching = false
    @Published var message: String?
    private var operation: Task<Void, Never>?
    private var generation = UUID()
    func start() {
        stop(); let generation = UUID(); self.generation = generation
        servers = []; searching = true; message = nil
        #if DEBUG && targetEnvironment(simulator)
        // Inspect each login layout without changing local network settings or saved sessions.
        if LoginPreview.enabled {
            let arguments = ProcessInfo.processInfo.arguments
            if arguments.contains("--preview-local-server"),
               let fixture = DiscoveredServer.parse(Data(#"{"Name":"Jellyfin — serveur de démonstration","Address":"http://jellyfin.example:8096"}"#.utf8)) {
                servers = [fixture]; searching = false
                return
            }
            if arguments.contains("--preview-no-local-server") {
                searching = false
                return
            }
        }
        #endif
        operation = Task { [self] in
            do {
                try await LocalServerDiscovery.search { [weak self] server in
                    Task { @MainActor in
                        guard let self, self.generation == generation else { return }
                        if !self.servers.contains(where: { $0.id == server.id }) { self.servers.append(server) }
                    }
                }
                guard !Task.isCancelled else { return }
                searching = false
                if servers.isEmpty { message = "Aucun serveur trouvé. Vérifiez l’accès au réseau local dans Réglages, votre réseau Wi-Fi ou Ethernet, ou saisissez l’adresse manuellement." }
            } catch {
                guard !Task.isCancelled else { return }
                searching = false
                if let error = error as? POSIXError, error.code == .EPERM || error.code == .EACCES {
                    message = "La découverte locale est bloquée. Autorisez le réseau local dans Réglages et vérifiez les droits réseau de l’application. La saisie manuelle reste disponible."
                } else { message = "La recherche locale a échoué. Vérifiez votre connexion réseau ou saisissez l’adresse manuellement." }
            }
        }
    }
    func stop() { generation = UUID(); operation?.cancel(); operation = nil; searching = false }
}

enum LoginServerStep { case automatic, manual, credentials }

struct LoginServerIdentity: View {
    let server: DiscoveredServer
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "server.rack").font(.body).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(server.name).font(.body).lineLimit(2)
                Text(server.address.url.absoluteString.replacingOccurrences(of: "^https?://", with: "", options: .regularExpression))
                    .font(.caption).foregroundStyle(.secondary).lineLimit(2)
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 44)
    }
}

struct LoginLocalServerChoice: View {
    let servers: [DiscoveredServer]
    @Binding var selectedID: String?
    let connect: (DiscoveredServer) -> Void
    let manual: () -> Void
    @Environment(\.colorScheme) private var colorScheme
    private var selected: DiscoveredServer? { servers.first { $0.id == selectedID } ?? servers.first }

    var body: some View {
        VStack(spacing: 24) {
            if servers.count == 1, let selected {
                LoginServerIdentity(server: selected)
            } else {
                ForEach(servers) { server in
                    Button { selectedID = server.id } label: {
                        HStack {
                            LoginServerIdentity(server: server)
                            if selected?.id == server.id { Image(systemName: "checkmark") }
                        }
                    }
                    .accessibilityValue(selected?.id == server.id ? "Sélectionné" : "")
                }
            }
            Button {
                if let selected { connect(selected) }
            } label: {
                Text("Se connecter").frame(maxWidth: .infinity, minHeight: 32)
            }
            #if os(iOS)
            .buttonStyle(.glassProminent)
            .foregroundStyle(colorScheme == .dark ? .black : .white)
            #endif
            .disabled(selected == nil)
            Button("Se connecter manuellement", systemImage: "keyboard", action: manual)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
    }
}

struct LoginDiscoveryStatus: View {
    @ObservedObject var discovery: LocalDiscoveryModel
    var body: some View {
        if discovery.searching, discovery.servers.isEmpty {
            ProgressView("Recherche locale…")
                .font(.footnote).foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
        } else if let message = discovery.message {
            Text(message).font(.caption).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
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
