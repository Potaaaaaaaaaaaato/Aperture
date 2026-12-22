import ApertureCore
import SwiftUI

@main
struct ApertureApp: App {
    @AppStorage(AppAppearance.storageKey) private var appearance: AppAppearance = .dark
    @StateObject private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            Group {
                if LoginPreview.enabled { LoginView() }
                else if model.isRestoring { ProgressView("Aperture") }
                else if let client = model.client { MainView(client: client) }
                else { LoginView() }
            }
            .environmentObject(model)
            .preferredColorScheme(appearance.colorScheme)
            .background(ApertureStyle.background)
            .task { if !LoginPreview.enabled { await model.restore() } }
        }
    }
}
