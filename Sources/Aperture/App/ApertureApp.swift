import ApertureCore
import SwiftUI

@main
struct ApertureApp: App {
    @AppStorage(AppAppearance.storageKey) private var appearance: AppAppearance = .dark
    @StateObject private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            Group {
                if model.isRestoring { ProgressView("Aperture") }
                else if let client = model.client { MainView(client: client) }
                else { LoginView() }
            }
            .environmentObject(model)
            .preferredColorScheme(appearance.colorScheme)
            .background(ApertureStyle.background)
            .task { await model.restore() }
        }
    }
}
