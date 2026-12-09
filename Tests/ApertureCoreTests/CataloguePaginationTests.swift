import XCTest
@testable import ApertureCore

final class CataloguePaginationTests: XCTestCase {
    private func page(_ ids: [String], total: Int? = nil) throws -> ItemPage {
        var object: [String: Any] = ["Items": ids.map { ["Id": $0, "Name": $0] }]
        if let total { object["TotalRecordCount"] = total }
        return try JSONDecoder().decode(ItemPage.self, from: JSONSerialization.data(withJSONObject: object))
    }

    func testContinuousCatalogueKeepsEarlierPagesAndStopsAtServerTotal() throws {
        var pagination = CataloguePagination()
        pagination.append(try page((0..<40).map(String.init), total: 85))
        XCTAssertEqual(pagination.nextStart, 40)
        XCTAssertTrue(pagination.hasMore)
        pagination.append(try page((40..<80).map(String.init), total: 85))
        XCTAssertEqual(pagination.items.count, 80)
        pagination.append(try page((80..<85).map(String.init), total: 85))
        XCTAssertEqual(pagination.items.count, 85)
        XCTAssertEqual(pagination.items.first?.id, "0")
        XCTAssertEqual(pagination.nextStart, 85)
        XCTAssertFalse(pagination.hasMore)
    }

    func testOverlappingPagesAreDeduplicatedWithoutBreakingServerOffset() throws {
        var pagination = CataloguePagination()
        pagination.append(try page(["a", "b"], total: 5))
        pagination.append(try page(["b", "c"], total: 5))
        XCTAssertEqual(pagination.items.map(\.id), ["a", "b", "c"])
        XCTAssertEqual(pagination.nextStart, 4)
        XCTAssertTrue(pagination.hasMore)
    }

    func testRepeatedOrEmptyPageCannotCauseEndlessLoading() throws {
        var repeated = CataloguePagination()
        repeated.append(try page(["a", "b"], total: 100))
        repeated.append(try page(["a", "b"], total: 100))
        XCTAssertFalse(repeated.hasMore)
        var empty = CataloguePagination()
        empty.append(try page([], total: 100))
        XCTAssertFalse(empty.hasMore)
    }

    func testServersWithoutTotalsContinueUntilAShortPage() throws {
        var pagination = CataloguePagination()
        pagination.append(try page((0..<40).map(String.init)))
        XCTAssertTrue(pagination.hasMore)
        pagination.append(try page(["last"]))
        XCTAssertFalse(pagination.hasMore)
        XCTAssertEqual(pagination.items.count, 41)
    }
}
