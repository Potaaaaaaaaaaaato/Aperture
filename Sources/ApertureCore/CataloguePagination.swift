import Foundation

/// Keeps lightweight catalogue metadata. Images and detail payloads are loaded
/// separately, so a continuous library does not retain every decoded poster.
public struct CataloguePagination {
    public private(set) var items: [MediaItem] = []
    public private(set) var nextStart = 0
    public private(set) var hasMore = true
    private var knownIDs: Set<String> = []

    public init() {}

    public mutating func append(_ page: ItemPage, pageSize: Int = 40) {
        let initialCount = items.count
        for item in page.Items where knownIDs.insert(item.id).inserted { items.append(item) }
        // The server offset counts returned records, including overlapping ones.
        nextStart += page.Items.count
        guard !page.Items.isEmpty, items.count > initialCount else { hasMore = false; return }
        hasMore = page.TotalRecordCount.map { nextStart < $0 } ?? (page.Items.count >= pageSize)
    }
}
