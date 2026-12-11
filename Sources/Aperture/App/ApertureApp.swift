import ApertureCore
import SwiftUI

@main
struct ApertureApp: App {
    @StateObject private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            Group {
                if model.isRestoring { ProgressView("Aperture") }
                else if let client = model.client { MainView(client: client) }
                else { LoginView() }
            }
            .environmentObject(model)
            .preferredColorScheme(.dark)
            .tint(.white)
            .background(ApertureStyle.background)
            .task { await model.restore() }
        }
    }
}
