import SwiftUI
import UIKit

enum ApertureStyle {
    static let background = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.035, green: 0.035, blue: 0.04, alpha: 1)
            : UIColor(white: 0.96, alpha: 1)
    })
    static let surface = Color(uiColor: UIColor { traits in
        UIColor(white: traits.userInterfaceStyle == .dark ? 0.10 : 0.90, alpha: 1)
    })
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

enum AppAppearance: String, CaseIterable {
    case system, light, dark
    static let storageKey = "tv.appearance"
    var label: String {
        switch self { case .system: return "Système"; case .light: return "Clair"; case .dark: return "Sombre" }
    }
    var colorScheme: ColorScheme? {
        switch self { case .system: return nil; case .light: return .light; case .dark: return .dark }
    }
}
