import SwiftUI

enum ApertureStyle {
    static let background = Color(red: 0.035, green: 0.035, blue: 0.04)
    static let surface = Color(white: 0.10)
    static let pageInset: CGFloat = 64
    static let sectionGap: CGFloat = 48
    static let posterWidth: CGFloat = 190
    static let posterCaptionSpacing: CGFloat = 32
}

struct StatusView: View {
    let title: String
    let message: String
    var actionTitle: String = "Réessayer"
    var action: (() -> Void)?

    var body: some View {
        VStack(spacing: 24) {
            Text(title).font(.title2.bold())
            Text(message).font(.body).foregroundStyle(.secondary).multilineTextAlignment(.center).frame(maxWidth: 720)
            if let action { Button(actionTitle, action: action).padding(.top, 8) }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(60)
    }
}
