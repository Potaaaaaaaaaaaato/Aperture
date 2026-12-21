import ApertureCore
import SwiftUI
import ImageIO

final class ArtworkCache: @unchecked Sendable {
    static let shared = ArtworkCache()
    private let cache = NSCache<NSString, UIImage>()
    private init() {
        cache.totalCostLimit = 32 * 1024 * 1024
        cache.countLimit = 80
    }
    func clear() { cache.removeAllObjects() }
    func load(url: URL, client: JellyfinClient, account: String, maxPixel: Int) async throws -> UIImage? {
        let key = "\(account)|\(url.absoluteString)|\(maxPixel)" as NSString
        if let image = cache.object(forKey: key) { return image }
        let data = try await client.imageData(url)
        try Task.checkCancellation()
        let image = await Task.detached(priority: .utility) { () -> UIImage? in
            guard let source = CGImageSourceCreateWithData(data as CFData, [kCGImageSourceShouldCache: false] as CFDictionary),
                  let cg = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                    kCGImageSourceCreateThumbnailFromImageAlways: true,
                    kCGImageSourceCreateThumbnailWithTransform: true,
                    kCGImageSourceThumbnailMaxPixelSize: maxPixel,
                    kCGImageSourceShouldCacheImmediately: true
                  ] as CFDictionary) else { return nil }
            return UIImage(cgImage: cg)
        }.value
        try Task.checkCancellation()
        if let image, let cg = image.cgImage { cache.setObject(image, forKey: key, cost: cg.bytesPerRow * cg.height) }
        return image
    }
}

struct ArtworkView: View {
    let item: MediaItem
    let client: JellyfinClient
    var width: CGFloat = ApertureStyle.posterWidth
    var backdrop = false
    @State private var image: UIImage?

    var body: some View {
        ZStack {
            ApertureStyle.surface
            if let image {
                Image(uiImage: image).resizable().aspectRatio(contentMode: .fill)
            } else {
                Image(systemName: backdrop ? "film" : "play.rectangle").font(.largeTitle).foregroundStyle(.tertiary)
            }
        }
        .frame(width: width, height: width / (backdrop ? 16 / 9 : 2 / 3))
        .clipped()
        .task(id: item.id) {
            image = nil
            guard let url = try? await client.imageURL(item, width: Int(width * 2), backdrop: backdrop) else { return }
            let session = await client.session
            let loaded = try? await ArtworkCache.shared.load(url: url, client: client, account: session.server.url.absoluteString + session.user.Id, maxPixel: Int(width * 2))
            guard !Task.isCancelled else { return }
            image = loaded
        }
        .onDisappear { image = nil }
    }
}
