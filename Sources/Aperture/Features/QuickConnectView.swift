import ApertureCore
import SwiftUI

struct QuickConnectLoginView: View {
    let server: String
    @EnvironmentObject private var app: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var request: JellyfinClient.QuickConnectRequest?
    @State private var message: String?
    @State private var busy = false
    @State private var operation: Task<Void, Never>?

    var body: some View {
        VStack(spacing: 30) {
            Text("Connexion rapide Jellyfin").font(.title2.bold())
            VStack(spacing: 24) {
                if let request {
                    Text(request.Code).font(.system(.largeTitle, design: .monospaced).bold())
                        .accessibilityLabel("Code : " + request.Code)
                    Text("Depuis Jellyfin sur un appareil déjà connecté, ouvrez votre profil, puis Connexion rapide, et saisissez ce code pour autoriser Aperture.")
                    Button("J’ai autorisé la connexion") { complete() }
                        .disabled(busy)
                    Button("Générer un nouveau code") { begin() }.disabled(busy)
                } else if !busy {
                    Button("Générer un code") { begin() }
                }
                if busy { ProgressView() }
                if let message { Text(message).font(.callout).foregroundStyle(.secondary) }
            }
            .frame(maxWidth: 900)
            Button("Annuler") { dismiss() }
        }
        .padding(60)
        .frame(width: 1100, height: 850)
        .background(ApertureStyle.background)
        .onExitCommand { dismiss() }
        .task { begin() }
        .onDisappear { operation?.cancel(); request = nil }
    }

    private func begin() {
        operation?.cancel()
        request = nil
        busy = true; message = nil
        operation = Task { @MainActor in
            defer { busy = false }
            do {
                let result = try await JellyfinClient.beginQuickConnect(server: ServerAddress(server), deviceID: app.deviceID)
                try Task.checkCancellation()
                request = result
            } catch {
                if !Task.isCancelled {
                    message = "Impossible de générer un code. Vérifiez le serveur, votre connexion et l’activation de la connexion rapide dans Jellyfin. " + AppModel.message(error)
                }
            }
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
            } catch {
                if !Task.isCancelled {
                    message = "La connexion n’a pas abouti. Si le code a expiré, générez-en un nouveau. " + AppModel.message(error)
                }
            }
        }
    }
}

struct AuthorizeQuickConnectView: View {
    let client: JellyfinClient
    @State private var code = ""
    @State private var busy = false
    @State private var message: String?
    @State private var confirm = false
    @FocusState private var authorizeFocused: Bool
    @State private var operation: Task<Void, Never>?
    private var normalizedCode: String { code.filter { !$0.isWhitespace }.uppercased() }

    var body: some View {
        VStack(alignment: .leading, spacing: 32) {
            Text("Sur l’autre application, choisissez Connexion rapide sur le même serveur Jellyfin, puis saisissez son code ici. Elle sera connectée avec votre compte actuel.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: 16) {
                Text("Code de connexion").font(.headline)
                TextField("Saisir le code", text: $code)
                    .font(.system(.title2, design: .monospaced))
                    .multilineTextAlignment(.center)
                    .keyboardType(.numberPad)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .disabled(busy)
                    .onChange(of: code) { _, value in if !value.isEmpty { message = nil } }
            }

            Button { confirm = true } label: {
                Text("Autoriser la connexion")
                    .foregroundColor(authorizeFocused ? .black : Color.primary)
                    .frame(maxWidth: .infinity)
            }
            .focused($authorizeFocused)
            .disabled(normalizedCode.isEmpty || busy)
            if busy { ProgressView() }
            if let message {
                Text(message).font(.callout)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.updatesFrequently)
            }
        }
        .frame(width: 720)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(60)
        .navigationTitle("Connexion rapide")
        .onDisappear { operation?.cancel() }
        .confirmationDialog("Connecter cette application à votre compte Jellyfin ?", isPresented: $confirm, titleVisibility: .visible) {
            Button("Autoriser") { authorize() }
            Button("Annuler", role: .cancel) { }
        } message: {
            Text("Vérifiez que le code \(normalizedCode) est bien celui affiché par l’application que vous souhaitez connecter.")
        }
    }

    private func authorize() {
        let submittedCode = normalizedCode
        busy = true
        message = nil
        operation = Task { @MainActor in
            defer { busy = false }
            do {
                let authorized = try await client.authorizeQuickConnect(code: submittedCode)
                try Task.checkCancellation()
                if authorized {
                    code = ""
                    message = "Connexion autorisée. Vous pouvez revenir dans l’autre application."
                } else {
                    message = "Code inconnu ou expiré. Demandez un nouveau code dans l’autre application."
                }
            } catch {
                guard !Task.isCancelled else { return }
                message = "Impossible d’autoriser la connexion. Vérifiez le code, votre connexion et l’activation de la connexion rapide sur le serveur, puis réessayez."
            }
        }
    }
}
