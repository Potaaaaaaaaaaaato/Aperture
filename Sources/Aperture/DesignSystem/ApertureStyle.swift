import ApertureCore
import SwiftUI
import UIKit

enum ApertureStyle {
    static let background = Color(uiColor: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
            return UIColor(red: 0.035, green: 0.035, blue: 0.04, alpha: 1)
        }
        #if os(iOS)
        return .systemBackground
        #else
        return UIColor(white: 0.96, alpha: 1)
        #endif
    })
    static let surface = Color(uiColor: UIColor { traits in
        if traits.userInterfaceStyle == .dark { return UIColor(white: 0.10, alpha: 1) }
        #if os(iOS)
        return .secondarySystemBackground
        #else
        return UIColor(white: 0.90, alpha: 1)
        #endif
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


struct ApplicationCreditsView: View {
    private static let pages: [String] = {
        guard let url = Bundle.main.url(forResource: "ApplicationCredits", withExtension: "txt"),
              let text = try? String(contentsOf: url, encoding: .utf8) else {
            return ["Les crédits sont indisponibles dans cette installation."]
        }
        var result: [String] = []
        var page = ""
        var lines = 0
        for line in text.components(separatedBy: "\n") {
            if (page.count + line.count > 800 || lines >= 12), !page.isEmpty {
                result.append(page)
                page = ""
                lines = 0
            }
            page += line + "\n"
            lines += 1
        }
        if !page.isEmpty { result.append(page) }
        return result
    }()

    #if os(tvOS)
    @State private var page = 0
    @FocusState private var readerFocused: Bool
    #endif

    var body: some View {
        #if os(tvOS)
        VStack(alignment: .leading, spacing: 24) {
            Text(Self.pages[page])
                .font(.body)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            Text("↑ ↓ Faire défiler · Page \(page + 1) sur \(Self.pages.count)")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(48)
        .focusable()
        .focused($readerFocused)
        .focusEffectDisabled()
        .defaultFocus($readerFocused, true)
        .onAppear { readerFocused = true }
        .onMoveCommand { direction in
            switch direction {
            case .down, .right: page = min(page + 1, Self.pages.count - 1)
            case .up, .left: page = max(page - 1, 0)
            default: break
            }
        }
        .navigationTitle("Crédits et licences")
        #else
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 24) {
                ForEach(Self.pages.indices, id: \.self) { index in
                    Text(Self.pages[index])
                        .font(.body)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .textSelection(.enabled)
                }
            }
            .padding()
        }
        .navigationTitle("Crédits et licences")
        #endif
    }
}
