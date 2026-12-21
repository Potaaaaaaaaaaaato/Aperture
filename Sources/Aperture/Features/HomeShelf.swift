import SwiftUI
import ApertureCore

struct HomeShelf: View {
    let title: String
    let items: [MediaItem]
    let client: JellyfinClient
    @EnvironmentObject private var actions: HomeContentActions
    @EnvironmentObject private var favorites: FavoritesModel
    @EnvironmentObject private var playbackUpdates: PlaybackUpdatesModel
    @State private var edges = ScrollEdges()
    @State private var selectedItem: MediaItem?
    private let verticalInset: CGFloat = 20

    private struct ScrollEdges: Equatable {
        var leading = false
        var trailing = false
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            Text(title).font(.title2.bold())
            ScrollView(.horizontal) {
                LazyHStack(alignment: .top, spacing: 28) {
                    ForEach(items) { item in
                        actionCard(item)
                    }
                }
                .padding(.vertical, verticalInset)
            }
            .scrollClipDisabled()
            .onScrollGeometryChange(for: ScrollEdges.self) { geometry in
                let offset = geometry.contentOffset.x + geometry.contentInsets.leading
                let extent = max(0, geometry.contentSize.width + geometry.contentInsets.leading
                    + geometry.contentInsets.trailing - geometry.containerSize.width)
                return ScrollEdges(leading: offset > 1, trailing: extent - offset > 1)
            } action: { _, updated in
                edges = updated
            }
            .overlay(alignment: .topLeading) {
                if edges.leading { arrow("chevron.left").offset(x: -32, y: arrowY) }
            }
            .overlay(alignment: .topTrailing) {
                if edges.trailing { arrow("chevron.right").offset(x: 32, y: arrowY) }
            }
        }
        .navigationDestination(item: $selectedItem) { item in
            DetailView(item: item, client: client)
        }
    }

    private func actionCard(_ item: MediaItem) -> some View {
        Menu { menuActions(item) } label: {
            PosterCard(item: item, client: client)
        } primaryAction: {
            selectedItem = item
        }
        .menuStyle(.button)
        .buttonStyle(PosterButtonStyle())
        .accessibilityHint("Maintenez appuyé pour afficher les actions")
    }

    @ViewBuilder
    private func menuActions(_ item: MediaItem) -> some View {
        Button(actions.isPlayed(item) ? "Marquer comme non vu" : "Marquer comme vu",
               systemImage: actions.isPlayed(item) ? "eye.slash" : "checkmark") {
            Task { await actions.togglePlayed(item, client: client, updates: playbackUpdates) }
        }
        .disabled(actions.saving.contains(item.id))
        Button("Masquer de l’accueil", systemImage: "eye.slash") { actions.hide(item) }
        Button(favorites.contains(item) ? "Retirer des favoris" : "Ajouter aux favoris",
               systemImage: favorites.contains(item) ? "heart.slash" : "heart") {
            Task { await actions.toggleFavorite(item, client: client, favorites: favorites) }
        }
        .disabled(favorites.saving.contains(item.id))
    }

    private var arrowY: CGFloat { verticalInset + ApertureStyle.posterWidth * 0.75 - 10 }

    private func arrow(_ symbol: String) -> some View {
        Image(systemName: symbol)
            .font(.system(size: 20, weight: .semibold))
            .foregroundStyle(.secondary)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
