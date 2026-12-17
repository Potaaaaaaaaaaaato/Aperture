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
                if app.isRestoring { ProgressView("Aperture") }
                else if let client = app.client { MobileLibrary(client: client).id(app.session?.user.Id) }
                else { MobileLogin() }
            }
            .environmentObject(app)
            .preferredColorScheme(app.client == nil ? nil : appearance.colorScheme)
            .tint(.primary)
            .task { await app.restore() }
        }
    }
}

struct MobileLogin: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var app: AppModel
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
        .onDisappear { loginTask?.cancel(); password = "" }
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

    private var connectionForm: some View {
        VStack(alignment: .leading, spacing: 28) {
            VStack(spacing: 16) {
                TextField("Adresse du serveur", text: $server, prompt: Text("Adresse du serveur").foregroundStyle(.secondary))
                    .keyboardType(.URL).textContentType(.URL)
                    .focused($field, equals: .server).submitLabel(.next)
                    .onSubmit { field = .username }
                    .mobileField()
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
            Button("Découvrir le lecteur", systemImage: "play.rectangle") { sample = .sample }
                .frame(maxWidth: .infinity, minHeight: 44)
            Text("Connectez votre serveur Jellyfin pour retrouver vos films et vos séries.")
                .font(.footnote).foregroundStyle(.secondary)
        }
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
