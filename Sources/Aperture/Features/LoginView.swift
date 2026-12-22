import ApertureCore
import SwiftUI

struct LoginView: View {
    private enum Field: Hashable { case server, username, password, connect, quick, sample }
    @EnvironmentObject private var app: AppModel
    @State private var server = ""
    @State private var username = ""
    @State private var password = ""
    @State private var busy = false
    @State private var error: String?
    @State private var task: Task<Void, Never>?
    @State private var quickConnect = false
    @State private var sample: PlaybackRequest?
    @FocusState private var focused: Field?

    var body: some View {
        HStack(spacing: 100) {
            VStack(alignment: .leading, spacing: 26) {
                Image(systemName: "circle.lefthalf.filled").font(.system(size: 60, weight: .light))
                Text("Aperture").font(.system(size: 68, weight: .bold))
                Text("Votre bibliothèque.\nLe plaisir du cinéma.")
                    .font(.system(size: 34, weight: .medium)).foregroundStyle(.secondary)
            }
            .frame(maxWidth: 620, alignment: .leading)

            VStack(alignment: .leading, spacing: 24) {
                Text("Connexion à Jellyfin").font(.title2.bold())
                LocalDiscoveryView(server: $server)
                TextField("Adresse du serveur", text: $server)
                    .textContentType(.URL).keyboardType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled()
                    .focused($focused, equals: .server)
                TextField("Nom d’utilisateur", text: $username).textContentType(.username).textInputAutocapitalization(.never).autocorrectionDisabled()
                    .focused($focused, equals: .username)
                SecureField("Mot de passe", text: $password).textContentType(.password)
                    .textInputAutocapitalization(.never).autocorrectionDisabled()
                    .focused($focused, equals: .password)
                if let message = error ?? app.error {
                    Text(message).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
                Button {
                    busy = true
                    error = nil
                    task = Task {
                        defer { busy = false }
                        do { try await app.login(server: server, username: username, password: password); password = "" }
                        catch { if !Task.isCancelled { self.error = AppModel.message(error) } }
                    }
                } label: {
                    HStack { Text(busy ? "Connexion…" : "Se connecter"); if busy { ProgressView() } }
                        .frame(maxWidth: .infinity)
                }
                .disabled(busy || server.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || username.isEmpty)
                .focused($focused, equals: .connect)
                Button { quickConnect = true } label: {
                    Label("Connexion rapide Jellyfin", systemImage: "key.horizontal")
                        .frame(maxWidth: .infinity)
                }
                .disabled(server.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .focused($focused, equals: .quick)
                Text("Connectez votre serveur Jellyfin pour retrouver vos films et vos séries.")
                    .font(.callout).foregroundStyle(.secondary)
                Button { sample = .sample } label: {
                    Label("Découvrir le lecteur", systemImage: "play.rectangle")
                        .frame(maxWidth: .infinity)
                }
                .focused($focused, equals: .sample)
            }
            .frame(width: 560)
            .disabled(busy)
        }
        .padding(90)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(ApertureStyle.background)
        .sheet(isPresented: $quickConnect, onDismiss: { focused = .quick }) {
            QuickConnectLoginView(server: server)
        }
        .onDisappear { task?.cancel(); password = "" }
        .fullScreenCover(item: $sample, onDismiss: { focused = .sample }) { request in PlayerScreen(request: request) }
    }
}
