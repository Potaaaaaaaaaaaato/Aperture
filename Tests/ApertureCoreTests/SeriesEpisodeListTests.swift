import XCTest
@testable import ApertureCore

final class SeriesEpisodeListTests: XCTestCase {
    private func seasons() throws -> [MediaItem] {
        try JSONDecoder().decode(ItemPage.self, from: Data(#"{"Items":[{"Id":"s2","Type":"Season","IndexNumber":2,"Name":"Saison 2"},{"Id":"specials","Type":"Season","IndexNumber":0},{"Id":"s1","Type":"Season","IndexNumber":1,"Name":"Première partie"},{"Id":"s1","Type":"Season","IndexNumber":1}]}"#.utf8)).Items
    }
    private func page(_ ids: [String], total: Int? = nil) throws -> ItemPage {
        var object: [String:Any] = ["Items":ids.map { ["Id":$0,"Type":"Episode","Name":$0] }]
        if let total { object["TotalRecordCount"] = total }
        return try JSONDecoder().decode(ItemPage.self, from: JSONSerialization.data(withJSONObject: object))
    }

    func testSeasonsKeepNamesAndSpecialsButStartWithFirstRegularSeason() throws {
        var list = SeriesEpisodeList()
        list.configure(seasons: try seasons())
        XCTAssertEqual(list.seasons.map(\.id), ["specials","s1","s2"])
        XCTAssertEqual(list.selectedSeasonID, "s1")
        XCTAssertEqual(list.selectedSeasonTitle, "Première partie")
        XCTAssertEqual(list.seasons.first?.seasonTitle, "Épisodes spéciaux")
        XCTAssertTrue(list.select("specials"))
        XCTAssertEqual(list.request.seasonID, "specials")
    }

    func testEveryEpisodeBeyond40And80RemainsAccessible() throws {
        var list = SeriesEpisodeList()
        list.configure(seasons: try seasons())
        for range in [0..<40,40..<80,80..<93] {
            let request = list.request
            XCTAssertEqual(request.start, range.lowerBound)
            XCTAssertEqual(request.seasonID, "s1")
            XCTAssertTrue(list.append(try page(range.map { "e\($0)" }, total: 93), for: request))
        }
        XCTAssertEqual(list.pagination.items.count, 93)
        XCTAssertEqual(list.pagination.items.first?.id, "e0")
        XCTAssertEqual(list.pagination.items.last?.id, "e92")
        XCTAssertFalse(list.pagination.hasMore)
    }

    func testRapidSeasonChangesRejectOldResponsesEvenWhenReturningToSameSeason() throws {
        var list = SeriesEpisodeList()
        list.configure(seasons: try seasons())
        let old = list.request
        XCTAssertTrue(list.select("s2"))
        let seasonTwo = list.request
        XCTAssertFalse(list.append(try page(["old"]), for: old))
        XCTAssertTrue(list.select("s1"))
        XCTAssertFalse(list.append(try page(["old-same-season"]), for: old))
        XCTAssertFalse(list.append(try page(["season-two"]), for: seasonTwo))
        XCTAssertTrue(list.pagination.items.isEmpty)
        XCTAssertTrue(list.append(try page(["new"]), for: list.request))
        XCTAssertEqual(list.pagination.items.map(\.id), ["new"])
    }

    func testAllSeasonsAndUnknownSeasonDoNotMixPages() throws {
        var list = SeriesEpisodeList()
        list.configure(seasons: try seasons())
        let first = list.request
        XCTAssertFalse(list.select("unknown"))
        XCTAssertEqual(list.request, first)
        XCTAssertFalse(list.select("s1"))
        XCTAssertTrue(list.select(nil))
        XCTAssertNil(list.request.seasonID)
        XCTAssertEqual(list.selectedSeasonTitle, "Toutes les saisons")
        XCTAssertFalse(list.append(try page(["old-season"]), for: first))
        XCTAssertTrue(list.append(try page(["s1-e1","s2-e1"], total: 2), for: list.request))
        XCTAssertEqual(list.pagination.items.map(\.id), ["s1-e1","s2-e1"])
    }

    func testDuplicateResponsesOverlapsAndMissingTotalsCannotLoop() throws {
        var list = SeriesEpisodeList()
        list.configure(seasons: [])
        XCTAssertTrue(list.ready)
        XCTAssertNil(list.selectedSeasonID)
        let first = list.request
        XCTAssertTrue(list.append(try page((0..<40).map(String.init)), for: first))
        XCTAssertFalse(list.append(try page((0..<40).map(String.init)), for: first))
        XCTAssertTrue(list.append(try page(["39","40"]), for: list.request))
        XCTAssertEqual(list.pagination.items.count, 41)
        XCTAssertFalse(list.pagination.hasMore)
        var empty = SeriesEpisodeList()
        empty.configure(seasons: [])
        XCTAssertTrue(empty.append(try page([]), for: empty.request))
        XCTAssertFalse(empty.pagination.hasMore)
    }

    func testEpisodeNumberAndDoubleEpisodeMetadataRemainReadable() throws {
        let episode = try JSONDecoder().decode(MediaItem.self, from: Data(#"{"Id":"e","Type":"Episode","IndexNumber":41,"ParentIndexNumber":2,"SeasonId":"s2","Name":"Le retour"}"#.utf8))
        XCTAssertEqual(episode.episodeTitle, "Épisode 41 — Le retour")
        XCTAssertEqual(episode.ParentIndexNumber, 2)
        XCTAssertEqual(episode.SeasonId, "s2")
        let generic = try JSONDecoder().decode(MediaItem.self, from: Data(#"{"Id":"e","IndexNumber":3,"Name":"Épisode 3"}"#.utf8))
        XCTAssertEqual(generic.episodeTitle, "Épisode 3")
        let double = try JSONDecoder().decode(MediaItem.self, from: Data(#"{"Id":"e","IndexNumber":4,"IndexNumberEnd":5,"Name":"Final"}"#.utf8))
        XCTAssertEqual(double.episodeTitle, "Épisodes 4–5 — Final")
    }
}
