import SwiftUI

struct HomeShelf: View {
    let title: String
    let items: [MediaItem]
    let client: JellyfinClient
    @State private var edges = ScrollEdges()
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
                        NavigationLink(value: item) { PosterCard(item: item, client: client) }
                            .buttonStyle(PosterButtonStyle())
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
