import ApertureCore
import SwiftUI
#if os(iOS)
import UIKit
#endif

enum ApertureStyle {
    #if os(iOS)
    static let background = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.035, green: 0.035, blue: 0.04, alpha: 1)
            : .systemBackground
    })
    static let surface = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark ? UIColor(white: 0.10, alpha: 1) : .secondarySystemBackground
    })
    #else
    static let background = Color(red: 0.035, green: 0.035, blue: 0.04)
    static let surface = Color(white: 0.10)
    #endif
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
