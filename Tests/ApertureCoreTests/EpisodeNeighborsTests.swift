import XCTest
@testable import ApertureCore

final class EpisodeNeighborsTests: XCTestCase {
    private func items(_ ids: [String]) throws -> [MediaItem] {
        try ids.map { id in
            try JSONDecoder().decode(MediaItem.self, from: JSONSerialization.data(withJSONObject: ["Id": id, "Type": "Episode", "SeriesId": "series-1"]))
        }
    }

    func testMiddleEpisodeUsesBothSidesOfCurrentAnchor() throws {
        let neighbors = EpisodeNeighbors(currentID: "S01E02", seriesID: "series-1", items: try items(["S01E01", "S01E02", "S01E03"]))
        XCTAssertEqual(neighbors.previous?.id, "S01E01")
        XCTAssertEqual(neighbors.next?.id, "S01E03")
    }

    func testSeriesEdgesNeverSelectTheCurrentEpisodeAsItsOwnNeighbor() throws {
        let first = EpisodeNeighbors(currentID: "first", seriesID: "series-1", items: try items(["first", "last"]))
        XCTAssertNil(first.previous)
        XCTAssertEqual(first.next?.id, "last")
        let last = EpisodeNeighbors(currentID: "last", seriesID: "series-1", items: try items(["first", "last"]))
        XCTAssertEqual(last.previous?.id, "first")
        XCTAssertNil(last.next)
        let only = EpisodeNeighbors(currentID: "only", seriesID: "series-1", items: try items(["only"]))
        XCTAssertNil(only.previous); XCTAssertNil(only.next)
    }

    func testSeasonBoundaryAndMissingAnchor() throws {
        let neighbors = EpisodeNeighbors(currentID: "S02E01", seriesID: "series-1", items: try items(["S01E10", "S02E01", "S02E02"]))
        XCTAssertEqual(neighbors.previous?.id, "S01E10")
        let missing = EpisodeNeighbors(currentID: "absent", seriesID: "series-1", items: try items(["S01E10", "S02E01"]))
        XCTAssertNil(missing.previous); XCTAssertNil(missing.next)
    }

    func testDuplicateAndForeignEntriesAreNotPlayableNeighbors() throws {
        let foreign = try JSONDecoder().decode(MediaItem.self, from: Data(#"{"Id":"foreign","Type":"Episode","SeriesId":"other"}"#.utf8))
        let neighbors = EpisodeNeighbors(currentID: "current", seriesID: "series-1", items: try items(["previous", "current", "current"]) + [foreign])
        XCTAssertEqual(neighbors.previous?.id, "previous")
        XCTAssertNil(neighbors.next)
    }
}
