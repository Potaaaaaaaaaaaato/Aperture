import ApertureCore
import SwiftUI

struct LoginView: View {
    private enum Field: Hashable { case server, username, password, connect, quick, sample }
    @EnvironmentObject private var app: AppModel
    @StateObject private var discovery = LocalDiscoveryModel()
    @State private var step: LoginServerStep = .automatic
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
                if step == .automatic, !discovery.servers.isEmpty {
                    VStack(spacing: 28) {
                        ForEach(discovery.servers) { discovered in
                            TVLocalServerCard(server: discovered) { chooseServer(discovered) }
                        }
                        HStack(spacing: 20) {
                            Rectangle().fill(.primary.opacity(0.15)).frame(height: 1)
                            Text("ou").font(.callout).foregroundStyle(.secondary)
                            Rectangle().fill(.primary.opacity(0.15)).frame(height: 1)
                        }
                        .accessibilityHidden(true)
                        HStack {
                            Spacer(minLength: 0)
                            Button("Se connecter manuellement", action: enterManually)
                                .buttonStyle(.glass)
                                .buttonBorderShape(.capsule)
                            Spacer(minLength: 0)
                        }
                    }
                    .padding(.top, 56)
                    .padding(.bottom, 72)
                } else {
                    if step != .credentials {
                        TextField("Adresse du serveur", text: $server)
                            .textContentType(.URL).keyboardType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled()
                            .focused($focused, equals: .server)
                    }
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
                    if step == .credentials {
                        Button {
                            step = .automatic; password = ""; error = nil; focused = nil
                        } label: {
                            Label("Changer de serveur", systemImage: "arrow.left")
                                .frame(maxWidth: .infinity)
                        }
                    } else if step == .automatic {
                        LoginDiscoveryStatus(discovery: discovery)
                    }
                }
                Button { sample = .sample } label: {
                    Label("Découvrir le lecteur", systemImage: "play.rectangle")
                        .frame(maxWidth: .infinity)
                }
                .focused($focused, equals: .sample)
                Text("Connectez votre serveur Jellyfin pour retrouver vos films et vos séries.")
                    .font(.callout).foregroundStyle(.secondary)
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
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
        .task { discovery.start() }
        .onDisappear { discovery.stop(); task?.cancel(); password = "" }
        .onChange(of: server) { _, value in preserveManualEntry(value) }
        .onChange(of: username) { _, value in preserveManualEntry(value) }
        .onChange(of: password) { _, value in preserveManualEntry(value) }
        .fullScreenCover(item: $sample, onDismiss: { focused = .sample }) { request in PlayerScreen(request: request) }
    }

    private func chooseServer(_ discovered: DiscoveredServer) {
        step = .credentials
        server = discovered.address.url.absoluteString
        password = ""; error = nil; focused = .username
    }

    private func enterManually() {
        step = .manual; password = ""; error = nil; focused = .server
    }

    private func preserveManualEntry(_ value: String) {
        if step == .automatic, !value.isEmpty { step = .manual }
    }

}


private struct TVLocalServerCard: View {
    let server: DiscoveredServer
    let action: () -> Void
    @FocusState private var focused: Bool

    var body: some View {
        Button(action: action) {
            HStack(spacing: 22) {
                Image(systemName: "server.rack")
                    .font(.system(size: 36, weight: .regular))
                    .frame(width: 76, height: 76)
                    .background(focused ? Color.black.opacity(0.08) : Color.primary.opacity(0.08),
                                in: RoundedRectangle(cornerRadius: 18))
                    .overlay { RoundedRectangle(cornerRadius: 18).strokeBorder(.primary.opacity(0.12)) }
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 8) {
                    Text(server.name)
                        .font(.system(size: 28, weight: .semibold))
                        .lineLimit(2)
                    Text(server.address.url.absoluteString.replacingOccurrences(of: "^https?://", with: "", options: .regularExpression))
                        .font(.system(size: 22))
                        .foregroundStyle(focused ? Color.black.opacity(0.6) : Color.secondary)
                        .lineLimit(2)
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(size: 22, weight: .medium))
                    .foregroundStyle(focused ? Color.black.opacity(0.5) : Color.secondary)
                    .accessibilityHidden(true)
            }
            .foregroundStyle(focused ? Color.black : Color.primary)
            .padding(24)
            .frame(maxWidth: .infinity, minHeight: 128, alignment: .leading)
            .background(focused ? Color.white : ApertureStyle.surface,
                        in: RoundedRectangle(cornerRadius: 26))
            .overlay { RoundedRectangle(cornerRadius: 26).strokeBorder(.primary.opacity(focused ? 0 : 0.1)) }
            .contentShape(RoundedRectangle(cornerRadius: 26))
        }
        .buttonStyle(TVLocalServerCardStyle())
        .focused($focused)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Se connecter à ce serveur Jellyfin")
    }
}


private struct TVLocalServerCardStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? 0.85 : 1)
    }
}
