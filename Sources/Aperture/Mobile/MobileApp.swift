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
            .preferredColorScheme(appearance.colorScheme)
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
    @State private var busy = false
    @State private var error: String?
    @State private var sample: PlaybackRequest?
    @State private var loginTask: Task<Void, Never>?
    @FocusState private var field: Field?
    private enum Field { case server, username, password }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    VStack(alignment: .leading, spacing: 12) {
                        Image(systemName: "circle.lefthalf.filled").font(.largeTitle)
                        Text("Aperture").font(.largeTitle.bold())
                        Text("Votre bibliothèque.\nLe plaisir du cinéma.")
                            .font(.title2).foregroundStyle(.secondary)
                    }.padding(.vertical, 24)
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
                    Button("Découvrir le lecteur", systemImage: "play.rectangle") { sample = .sample }
                        .frame(maxWidth: .infinity, minHeight: 44)
                    Text("Connectez votre serveur Jellyfin pour retrouver vos films et vos séries.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                .padding(24).frame(maxWidth: 520).frame(maxWidth: .infinity)
                .disabled(busy)
            }
            .background(ApertureStyle.background)
            .scrollDismissesKeyboard(.interactively)
        }
        .fullScreenCover(item: $sample) { MobilePlayer(request: $0) }
        .onDisappear { loginTask?.cancel(); password = "" }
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
