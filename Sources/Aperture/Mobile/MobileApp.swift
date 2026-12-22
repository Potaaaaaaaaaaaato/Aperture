import SwiftUI
import ApertureCore

enum MobileAppearance: String, CaseIterable {
    case system, light, dark
    static let storageKey = "mobile.appearance"
    var label: String {
        switch self { case .system: return "Système"; case .light: return "Clair"; case .dark: return "Sombre" }
    }
    var colorScheme: ColorScheme? {
        switch self { case .system: return nil; case .light: return .light; case .dark: return .dark }
    }
}

@main
struct MobileApertureApp: App {
    @StateObject private var app = AppModel()
    @AppStorage(MobileAppearance.storageKey) private var appearance: MobileAppearance = .dark
    var body: some Scene {
        WindowGroup {
            Group {
                if LoginPreview.enabled { MobileLogin() }
                else if app.isRestoring { ProgressView("Aperture") }
                else if let client = app.client { MobileLibrary(client: client).id(app.session?.user.Id) }
                else { MobileLogin() }
            }
            .environmentObject(app)
            .preferredColorScheme(app.client == nil ? nil : appearance.colorScheme)
            .tint(.primary)
            .task { if !LoginPreview.enabled { await app.restore() } }
        }
    }
}

struct MobileLogin: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var app: AppModel
    @StateObject private var discovery = LocalDiscoveryModel()
    @State private var step: LoginServerStep = .automatic
    @State private var selectedServerID: String?
    @State private var chosenServer: DiscoveredServer?
    @State private var server = ""
    @State private var username = ""
    @State private var password = ""
    @State private var quickConnect = false
    @State private var busy = false
    @State private var error: String?
    @State private var sample: PlaybackRequest?
    @State private var loginTask: Task<Void, Never>?
    @FocusState private var field: Field?
    private enum Field { case server, username, password }
    @ScaledMetric(relativeTo: .largeTitle) private var landscapeIdentitySize: CGFloat = 48

    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                let landscape = UIDevice.current.userInterfaceIdiom == .pad
                    && geometry.size.width >= 850 && geometry.size.width > geometry.size.height
                ScrollView {
                    // AnyLayout preserves the form's identity and entered values on rotation.
                    let layout = landscape
                        ? AnyLayout(HStackLayout(alignment: .center, spacing: 64))
                        : AnyLayout(VStackLayout(alignment: .leading, spacing: 28))
                    layout {
                        identity(landscape: landscape)
                            .frame(maxWidth: landscape ? .infinity : nil, alignment: .leading)
                        connectionForm
                            .frame(maxWidth: landscape ? 460 : .infinity)
                    }
                    .padding(landscape ? 48 : 24)
                    .frame(maxWidth: landscape ? 1180 : 520)
                    .frame(maxWidth: .infinity, minHeight: landscape ? geometry.size.height : nil)
                    .disabled(busy)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .background(ApertureStyle.background)
        }
        .sheet(isPresented: $quickConnect) {
            MobileQuickConnect(server: server)
                .environmentObject(app)
        }
        .fullScreenCover(item: $sample) { MobilePlayer(request: $0) }
        .task { discovery.start() }
        .onDisappear { discovery.stop(); loginTask?.cancel(); password = "" }
        .onChange(of: server) { _, value in preserveManualEntry(value) }
        .onChange(of: username) { _, value in preserveManualEntry(value) }
        .onChange(of: password) { _, value in preserveManualEntry(value) }
    }

    private func identity(landscape: Bool) -> some View {
        VStack(alignment: .leading, spacing: landscape ? 20 : 12) {
            Image(systemName: "circle.lefthalf.filled")
                .font(landscape ? .system(size: landscapeIdentitySize, weight: .light) : .largeTitle)
            Text("Aperture")
                .font(landscape ? .system(size: landscapeIdentitySize, weight: .bold) : .largeTitle.bold())
            Text("Votre bibliothèque.\nLe plaisir du cinéma.")
                .font(.title2).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 24)
    }

    private var showingLocalServers: Bool { step == .automatic && !discovery.servers.isEmpty }

    private var connectionForm: some View {
        VStack(alignment: .leading, spacing: 28) {
            if showingLocalServers {
                if UIDevice.current.userInterfaceIdiom == .pad {
                    VStack(spacing: 28) {
                        ForEach(discovery.servers) { discovered in
                            MobileLocalServerCard(server: discovered) { chooseServer(discovered) }
                        }
                        HStack(spacing: 16) {
                            Rectangle().fill(.primary.opacity(0.15)).frame(height: 1)
                            Text("ou").font(.callout).foregroundStyle(.secondary)
                            Rectangle().fill(.primary.opacity(0.15)).frame(height: 1)
                        }
                        .accessibilityHidden(true)
                        Button("Se connecter manuellement", action: enterManually)
                            .buttonStyle(.glass)
                            .buttonBorderShape(.capsule)
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .padding(.bottom, 28)
                } else {
                    LoginLocalServerChoice(servers: discovery.servers, selectedID: $selectedServerID,
                                           connect: chooseServer, manual: enterManually)
                }
            } else {
                if step == .credentials, UIDevice.current.userInterfaceIdiom != .pad, let chosenServer {
                    LoginServerIdentity(server: chosenServer)
                }
                VStack(spacing: 16) {
                    if step != .credentials {
                        TextField("Adresse du serveur", text: $server, prompt: Text("Adresse du serveur").foregroundStyle(.secondary))
                            .keyboardType(.URL).textContentType(.URL)
                            .focused($field, equals: .server).submitLabel(.next)
                            .onSubmit { field = .username }
                            .mobileField()
                    }
                    TextField("Nom d’utilisateur", text: $username, prompt: Text("Nom d’utilisateur").foregroundStyle(.secondary))
                        .textContentType(.username).focused($field, equals: .username)
                        .submitLabel(.next).onSubmit { field = .password }
                        .mobileField()
                    SecureField("Mot de passe", text: $password, prompt: Text("Mot de passe").foregroundStyle(.secondary))
                        .textContentType(.password).focused($field, equals: .password)
                        .submitLabel(.go).onSubmit(connect)
                        .mobileField()
                }
                .textInputAutocapitalization(.never).autocorrectionDisabled()
                .textFieldStyle(.plain)
                if let message = error ?? app.error {
                    Text(message).font(.callout).foregroundStyle(.secondary)
                }
                Button(action: connect) {
                    HStack {
                        Text(busy ? "Connexion…" : "Se connecter")
                        if busy { ProgressView() }
                    }.frame(maxWidth: .infinity, minHeight: 32)
                }
                .buttonStyle(.glassProminent).foregroundStyle(colorScheme == .dark ? .black : .white)
                .disabled(busy || server.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || username.isEmpty)
                Button("Connexion rapide Jellyfin", systemImage: "key.horizontal") { quickConnect = true }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .disabled(server.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                if step == .credentials {
                    Button("Changer de serveur", systemImage: "arrow.left") {
                        step = .automatic; password = ""; error = nil; field = nil
                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                } else if step == .automatic {
                    LoginDiscoveryStatus(discovery: discovery)
                }
            }
            Button("Découvrir le lecteur", systemImage: "play.rectangle") { sample = .sample }
                .frame(maxWidth: .infinity, minHeight: 44)
            Text("Connectez votre serveur Jellyfin pour retrouver vos films et vos séries.")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }

    private func chooseServer(_ discovered: DiscoveredServer) {
        step = .credentials; chosenServer = discovered; selectedServerID = discovered.id
        server = discovered.address.url.absoluteString
        password = ""; error = nil; field = nil
    }

    private func enterManually() {
        step = .manual; password = ""; error = nil; field = nil
    }

    private func preserveManualEntry(_ value: String) {
        // A late discovery must not replace a form the user has started filling in.
        if step == .automatic, !value.isEmpty { step = .manual }
    }

    private func connect() {
        guard !busy, !server.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, !username.isEmpty else { return }
        busy = true; error = nil; field = nil
        loginTask = Task {
            defer { busy = false }
            do { try await app.login(server: server, username: username, password: password); password = "" }
            catch { if !Task.isCancelled { self.error = AppModel.message(error) } }
        }
    }
}

private struct MobileLocalServerCard: View {
    let server: DiscoveredServer
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                Image(systemName: "server.rack")
                    .font(.title2)
                    .frame(width: 56, height: 56)
                    .background(.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 14))
                    .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(.primary.opacity(0.1)) }
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 6) {
                    Text(server.name).font(.headline).lineLimit(2)
                    Text(server.address.url.absoluteString.replacingOccurrences(of: "^https?://", with: "", options: .regularExpression))
                        .font(.subheadline).foregroundStyle(.secondary).lineLimit(2)
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.body.weight(.medium)).foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
            .foregroundStyle(.primary)
            .padding(20)
            .frame(maxWidth: .infinity, minHeight: 100, alignment: .leading)
            .background(ApertureStyle.surface, in: RoundedRectangle(cornerRadius: 22))
            .overlay { RoundedRectangle(cornerRadius: 22).strokeBorder(.primary.opacity(0.08)) }
            .contentShape(RoundedRectangle(cornerRadius: 22))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Se connecter à ce serveur Jellyfin")
    }
}

private extension View {
    func mobileField() -> some View {
        self.padding(14).foregroundStyle(.primary)
            .background(ApertureStyle.surface, in: RoundedRectangle(cornerRadius: 10))
    }
}

private struct MobileQuickConnect: View {
    let server: String
    @EnvironmentObject private var app: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var request: JellyfinClient.QuickConnectRequest?
    @State private var message: String?
    @State private var busy = false
    @State private var operation: Task<Void, Never>?

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                if let request {
                    Text(request.Code).font(.system(.largeTitle, design: .monospaced).bold())
                        .accessibilityLabel("Code : " + request.Code)
                    Text("Depuis Jellyfin sur un appareil déjà connecté, ouvrez votre profil, puis Connexion rapide, et saisissez ce code pour autoriser Aperture.")
                    Button("J’ai autorisé la connexion") { complete() }
                        .buttonStyle(.glassProminent).disabled(busy)
                } else if !busy {
                    Button("Générer un code") { begin() }.buttonStyle(.glassProminent)
                }
                if busy { ProgressView() }
                if let message { Text(message).font(.callout).foregroundStyle(.secondary) }
            }
            .padding(32).frame(maxWidth: 520).frame(maxWidth: .infinity, maxHeight: .infinity)
            .navigationTitle("Connexion rapide")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Annuler") { dismiss() } } }
        }
        .task { begin() }
        .onDisappear { operation?.cancel(); request = nil }
    }

    private func begin() {
        busy = true; message = nil
        operation = Task { @MainActor in
            defer { busy = false }
            do {
                let result = try await JellyfinClient.beginQuickConnect(server: ServerAddress(server), deviceID: app.deviceID)
                try Task.checkCancellation()
                request = result
            } catch { if !Task.isCancelled { message = AppModel.message(error) } }
        }
    }

    private func complete() {
        guard let request else { return }
        busy = true; message = nil
        operation = Task { @MainActor in
            defer { busy = false }
            do {
                let session = try await JellyfinClient.completeQuickConnect(server: ServerAddress(server), deviceID: app.deviceID, secret: request.Secret)
                try Task.checkCancellation()
                guard let session else { message = "Ce code attend encore votre autorisation dans Jellyfin."; return }
                try app.acceptSession(session)
                dismiss()
            } catch { if !Task.isCancelled { message = AppModel.message(error) } }
        }
    }
}

// One store per server/account. Credentials are never persisted with downloaded metadata.
@MainActor
final class MobileDownloads: ObservableObject {
    struct Entry: Codable, Identifiable {
        let id: String
        let item: MediaItem
        var file: String?
        var error: String?
        var progress: Double = 0
    }
    @Published private(set) var entries: [Entry] = []
    @Published var message: String?
    private var directory: URL?
    private var operations: [String: Task<Void, Never>] = [:]
    private var transfers: [String: DownloadTransfer] = [:]
    private var identity: String?
    private var generations: [String: UUID] = [:]

    func configure(_ session: JellyfinSession) {
        let key = session.server.url.absoluteString + "\n" + session.user.Id
        guard identity != key else { return }
        operations.values.forEach { $0.cancel() }
        transfers.values.forEach { $0.cancel() }
        operations.removeAll(); transfers.removeAll()
        identity = key
        let encoded = Data(key.utf8).base64EncodedString().replacingOccurrences(of: "/", with: "_")
        let components = stride(from: 0, to: encoded.count, by: 120).map { offset in
            String(encoded.dropFirst(offset).prefix(120))
        }
        let root = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        directory = components.reduce(root.appendingPathComponent("Downloads")) { $0.appendingPathComponent($1) }.appendingPathComponent("files")
        do {
            try FileManager.default.createDirectory(at: directory!, withIntermediateDirectories: true)
            var excluded = directory!; var values = URLResourceValues(); values.isExcludedFromBackup = true
            try excluded.setResourceValues(values)
            let index = directory!.appendingPathComponent("index.json")
            if FileManager.default.fileExists(atPath: index.path) {
                entries = try JSONDecoder().decode([Entry].self, from: Data(contentsOf: index))
            } else { entries = [] }
            for i in entries.indices {
                if entries[i].file == nil { entries[i].error = "Téléchargement interrompu. Réessayez." }
                else if localURL(entries[i]) == nil { entries[i].file = nil; entries[i].error = "Fichier local introuvable. Réessayez." }
            }
            // Remove orphaned files left if the app stopped before its index was saved.
            let retained = Set(entries.compactMap(\.file) + ["index.json"])
            for file in try FileManager.default.contentsOfDirectory(at: directory!, includingPropertiesForKeys: nil) where !retained.contains(file.lastPathComponent) {
                try FileManager.default.removeItem(at: file)
            }
            try save()
        } catch { message = "Impossible d’ouvrir les téléchargements locaux." }
    }
    func entry(_ item: MediaItem) -> Entry? { entries.first { $0.id == item.id } }
    func active(_ item: MediaItem) -> Bool { operations[item.id] != nil }
    func localURL(_ entry: Entry) -> URL? {
        guard let file = entry.file, let url = directory?.appendingPathComponent(file), FileManager.default.fileExists(atPath: url.path) else { return nil }
        return url
    }
    private func save() throws {
        guard let directory else { return }
        try JSONEncoder().encode(entries).write(to: directory.appendingPathComponent("index.json"), options: .atomic)
    }
    func remove(_ entry: Entry) {
        generations[entry.id] = nil
        operations.removeValue(forKey: entry.id)?.cancel()
        transfers.removeValue(forKey: entry.id)?.cancel()
        do {
            if let url = localURL(entry) { try FileManager.default.removeItem(at: url) }
            entries.removeAll { $0.id == entry.id }
            try save()
        } catch { message = "Impossible de supprimer le fichier local." }
    }
    func start(_ item: MediaItem, client: JellyfinClient) {
        guard operations[item.id] == nil, entry(item)?.file == nil, let directory else { return }
        entries.removeAll { $0.id == item.id }
        entries.append(Entry(id: item.id, item: item))
        let scope = identity
        let generation = UUID(); generations[item.id] = generation
        operations[item.id] = Task { [self] in
            defer { if identity == scope, generations[item.id] == generation { operations[item.id] = nil; transfers[item.id] = nil } }
            do {
                try save()
                let request = try await client.downloadRequest(for: item)
                try Task.checkCancellation()
                let transfer = DownloadTransfer(server: await client.session.server) { [weak self] value in
                    Task { @MainActor in
                        guard let self, self.identity == scope, self.generations[item.id] == generation, self.operations[item.id] != nil,
                              let i = self.entries.firstIndex(where: { $0.id == item.id }) else { return }
                        self.entries[i].progress = value
                    }
                }
                guard identity == scope, generations[item.id] == generation else { return }
                transfers[item.id] = transfer
                let destination = directory.appendingPathComponent(UUID().uuidString + ".media")
                var retained = false
                defer { if !retained { try? FileManager.default.removeItem(at: destination) } }
                try await withTaskCancellationHandler {
                    try await transfer.download(request, to: destination)
                } onCancel: { transfer.cancel() }
                try Task.checkCancellation()
                guard identity == scope, let i = entries.firstIndex(where: { $0.id == item.id }) else {
                    try? FileManager.default.removeItem(at: destination); return
                }
                entries[i].file = destination.lastPathComponent; entries[i].progress = 1
                do { try save(); retained = true } catch {
                    entries[i].file = nil
                    try? FileManager.default.removeItem(at: destination)
                    throw error
                }
            } catch {
                guard !Task.isCancelled, identity == scope, let i = entries.firstIndex(where: { $0.id == item.id }) else { return }
                let text = AppModel.message(error)
                entries[i].error = text; message = text
                try? save()
            }
        }
    }
}

private final class DownloadTransfer: NSObject, URLSessionDownloadDelegate, @unchecked Sendable {
    private let server: ServerAddress
    private let progress: @Sendable (Double) -> Void
    private var continuation: CheckedContinuation<Void, Error>?
    private var destination: URL?
    private var failure: Error?
    private let lock = NSLock()
    private var cancelled = false
    private var session: URLSession?
    init(server: ServerAddress, progress: @escaping @Sendable (Double) -> Void) { self.server = server; self.progress = progress }
    func download(_ request: URLRequest, to destination: URL) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            lock.lock(); defer { lock.unlock() }
            guard !cancelled else { continuation.resume(throwing: CancellationError()); return }
            self.destination = destination; self.continuation = continuation
            let configuration = URLSessionConfiguration.ephemeral
            configuration.timeoutIntervalForRequest = 60
            configuration.timeoutIntervalForResource = 86400
            let session = URLSession(configuration: configuration, delegate: self, delegateQueue: nil)
            self.session = session
            session.downloadTask(with: request).resume()
        }
    }
    func cancel() {
        lock.lock(); cancelled = true; let session = session; lock.unlock()
        session?.invalidateAndCancel()
    }
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(request.url.map(server.contains) == true ? request : nil)
    }
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64,
                    totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
        progress(totalBytesExpectedToWrite > 0 ? min(1, Double(totalBytesWritten) / Double(totalBytesExpectedToWrite)) : 0)
    }
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        do {
            guard let http = downloadTask.response as? HTTPURLResponse else { throw ApertureError.invalidResponse }
            if http.statusCode == 403 { throw DownloadPermission.denied }
            if http.statusCode == 401 { throw ApertureError.unauthorized }
            guard http.statusCode == 200 else { throw ApertureError.http(http.statusCode) }
            guard let destination, (try location.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0) > 0,
                  !(http.mimeType?.contains("text/html") ?? false), !(http.mimeType?.contains("json") ?? false) else { throw ApertureError.invalidResponse }
            try FileManager.default.moveItem(at: location, to: destination)
        } catch { failure = error }
    }
    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        lock.lock(); let cancelled = cancelled; lock.unlock()
        let resultError = error ?? failure
        if cancelled, let destination { try? FileManager.default.removeItem(at: destination) }
        if let resultError { continuation?.resume(throwing: resultError) }
        else if cancelled { continuation?.resume(throwing: CancellationError()) }
        else { continuation?.resume() }
        continuation = nil; session.finishTasksAndInvalidate(); self.session = nil
    }
}

struct DownloadAction: View {
    let item: MediaItem
    let client: JellyfinClient
    @EnvironmentObject private var downloads: MobileDownloads
    var body: some View {
        if item.Type == "Movie" || item.Type == "Episode" {
            if let entry = downloads.entry(item), downloads.active(item) {
                Button("Annuler le téléchargement", systemImage: "xmark.circle") { downloads.remove(entry) }
            } else if downloads.entry(item)?.file != nil {
                Label("Téléchargé", systemImage: "checkmark.circle")
            } else {
                Button("Télécharger", systemImage: "arrow.down.circle") { downloads.start(item, client: client) }
            }
        }
    }
}

struct MobileDownloadsView: View {
    let client: JellyfinClient
    @EnvironmentObject private var downloads: MobileDownloads
    @Environment(\.dismiss) private var dismiss
    @State private var playback: PlaybackRequest?
    var body: some View {
        List {
            if downloads.entries.isEmpty { Text("Aucun téléchargement.") }
            ForEach(downloads.entries) { entry in
                VStack(alignment: .leading, spacing: 10) {
                    Text(entry.item.Type == "Episode" ? entry.item.episodeTitle : entry.item.title).font(.headline)
                    if let url = downloads.localURL(entry) {
                        Button("Lire hors connexion", systemImage: "play.fill") {
                            playback = PlaybackRequest(item: entry.item, start: 0, localURL: url)
                        }
                    } else if downloads.active(entry.item) {
                        ProgressView(value: entry.progress)
                        Text(entry.progress > 0 ? "\(Int(entry.progress * 100)) %" : "Préparation…").font(.caption)
                        Button("Annuler") { downloads.remove(entry) }
                    } else {
                        if let error = entry.error { Text(error).font(.callout) }
                        DownloadAction(item: entry.item, client: client)
                    }
                    if !downloads.active(entry.item) {
                        Button("Supprimer", role: .destructive) { downloads.remove(entry) }
                    }
                }.padding(.vertical, 6)
            }
        }
        .safeAreaInset(edge: .bottom) {
            Text("Gardez Aperture ouverte jusqu’à la fin du téléchargement. Un transfert interrompu peut être relancé.")
                .font(.footnote).foregroundStyle(.secondary).padding()
        }
        .buttonStyle(.borderless)
        .navigationTitle("Téléchargements")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Terminé") { dismiss() } } }
        .fullScreenCover(item: $playback) { MobilePlayer(request: $0) }
    }
}
