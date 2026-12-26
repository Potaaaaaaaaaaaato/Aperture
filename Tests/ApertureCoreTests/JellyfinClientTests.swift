import XCTest
@testable import ApertureCore

private final class FixtureProtocol: URLProtocol, @unchecked Sendable {
    static var handler: ((URLRequest) throws -> (Int, Data))?
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        do {
            let (code, data) = try XCTUnwrap(Self.handler)(request)
            let response = HTTPURLResponse(url: request.url!, statusCode: code, httpVersion: nil, headerFields: ["Content-Type": "application/json"])!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch { client?.urlProtocol(self, didFailWithError: error) }
    }
    override func stopLoading() {}
}

final class JellyfinClientTests: XCTestCase {
    func testPlayedMutationUsesCurrentUserAndConfirmedState() async throws {
        let client = try client { request in
            XCTAssertEqual(request.url?.path, "/jellyfin/UserPlayedItems/film-1")
            let query = URLComponents(url: request.url!, resolvingAgainstBaseURL: false)?.queryItems ?? []
            XCTAssertEqual(query.first { $0.name == "userId" }?.value, "user-1")
            if request.httpMethod == "POST" { return (200, Data(#"{"Played":true}"#.utf8)) }
            XCTAssertEqual(request.httpMethod, "DELETE")
            return (200, Data(#"{"Played":false}"#.utf8))
        }
        let played = try await client.setPlayed(itemID: "film-1", played: true)
        let unplayed = try await client.setPlayed(itemID: "film-1", played: false)
        XCTAssertTrue(played)
        XCTAssertFalse(unplayed)
        await client.close()
    }

    func testPlayedMutationRejectsErrorsAndUnconfirmedState() async throws {
        for status in [401, 403, 500, 200] {
            let client = try client { _ in (status, Data(#"{"Played":false}"#.utf8)) }
            do {
                _ = try await client.setPlayed(itemID: "film-1", played: true)
                XCTFail("Expected refused or unconfirmed update")
            } catch {
                XCTAssertEqual(error as? ApertureError, status == 401 ? .unauthorized : (status == 200 ? .invalidResponse : .http(status)))
            }
            await client.close()
        }
    }

    func testFavoriteMutationUsesCurrentUserAndServerConfirmedState() async throws {
        let client = try client { request in
            XCTAssertEqual(request.url?.path, "/jellyfin/UserFavoriteItems/film-1")
            let query = URLComponents(url: request.url!, resolvingAgainstBaseURL: false)?.queryItems ?? []
            XCTAssertEqual(query.first { $0.name == "userId" }?.value, "user-1")
            XCTAssertTrue(request.value(forHTTPHeaderField: "Authorization")?.contains("Token=\"test-token\"") == true)
            if request.httpMethod == "POST" { return (200, Data(#"{"IsFavorite":true}"#.utf8)) }
            XCTAssertEqual(request.httpMethod, "DELETE")
            return (200, Data(#"{"IsFavorite":false}"#.utf8))
        }
        let added = try await client.setFavorite(itemID: "film-1", favorite: true)
        let removed = try await client.setFavorite(itemID: "film-1", favorite: false)
        XCTAssertTrue(added); XCTAssertFalse(removed)
        await client.close()
    }

    func testFavoritesFilterPersistsAcrossContinuousPagesAndDoesNotAffectNormalLibrary() async throws {
        let client = try client { request in
            let query = URLComponents(url: request.url!, resolvingAgainstBaseURL: false)?.queryItems ?? []
            let start = query.first { $0.name == "startIndex" }?.value
            if start == "0" || start == "40" {
                XCTAssertEqual(query.first { $0.name == "isFavorite" }?.value, "true")
                XCTAssertEqual(query.first { $0.name == "includeItemTypes" }?.value, "Movie,Series")
                XCTAssertEqual(query.first { $0.name == "userId" }?.value, "user-1")
                XCTAssertEqual(query.first { $0.name == "sortBy" }?.value, "SortName")
                XCTAssertEqual(query.first { $0.name == "sortOrder" }?.value, "Ascending")
            } else { XCTAssertNil(query.first { $0.name == "isFavorite" }) }
            return (200, Data(#"{"Items":[]}"#.utf8))
        }
        _ = try await client.items(favoritesOnly: true)
        _ = try await client.items(start: 40, favoritesOnly: true)
        _ = try await client.items(start: 80)
        await client.close()
    }

    func testFavoriteFailureAndUnconfirmedResponseAreNotReportedAsSuccess() async throws {
        for status in [401, 403, 500, 200] {
            let client = try client { _ in (status, Data(#"{"IsFavorite":false}"#.utf8)) }
            do {
                _ = try await client.setFavorite(itemID: "film-1", favorite: true)
                XCTFail("Expected refused or unconfirmed update")
            } catch {
                let expected: ApertureError = status == 401 ? .unauthorized : (status == 200 ? .invalidResponse : .http(status))
                XCTAssertEqual(error as? ApertureError, expected)
            }
            await client.close()
        }
    }

    func testFavoriteFlagDecodesForFilmAndSeriesAndDefaultsToFalse() throws {
        for type in ["Movie", "Series"] {
            let data = try JSONSerialization.data(withJSONObject: ["Id":"item-1", "Type":type, "UserData":["IsFavorite":true]])
            let item = try JSONDecoder().decode(MediaItem.self, from: data)
            XCTAssertTrue(item.isFavorite)
        }
        XCTAssertFalse(try item().isFavorite)
    }

    func testResumeReadsFreshServerOrderAndRemovalForCurrentAccount() async throws {
        var calls = 0
        let client = try client { request in
            calls += 1
            XCTAssertEqual(request.url?.path, "/jellyfin/UserItems/Resume")
            XCTAssertEqual(request.httpMethod, "GET")
            let query = URLComponents(url: request.url!, resolvingAgainstBaseURL: false)?.queryItems ?? []
            XCTAssertEqual(query.first { $0.name == "userId" }?.value, "user-1")
            XCTAssertEqual(query.first { $0.name == "limit" }?.value, "12")
            XCTAssertTrue(request.value(forHTTPHeaderField: "Authorization")?.contains("Token=\"test-token\"") == true)
            if calls == 1 { return (200, Data(#"{"Items":[{"Id":"old"},{"Id":"played"}]}"#.utf8)) }
            if calls == 2 { return (200, Data(#"{"Items":[{"Id":"played","UserData":{"PlaybackPositionTicks":450000000}},{"Id":"old"}]}"#.utf8)) }
            return (200, Data(#"{"Items":[]}"#.utf8))
        }
        let first = try await client.resume()
        let refreshed = try await client.resume()
        let empty = try await client.resume()
        XCTAssertEqual(first.map(\.id), ["old","played"])
        XCTAssertEqual(refreshed.map(\.id), ["played","old"])
        XCTAssertEqual(refreshed.first?.resumeSeconds, 45)
        XCTAssertTrue(empty.isEmpty)
        XCTAssertEqual(calls, 3)
        await client.close()
    }

    func testSeasonListUsesSeriesEndpointWithoutTheCatalogueLimit() async throws {
        let client = try client { request in
            XCTAssertEqual(request.url?.path, "/jellyfin/Shows/series-1/Seasons")
            XCTAssertEqual(request.httpMethod, "GET")
            let query = URLComponents(url: request.url!, resolvingAgainstBaseURL: false)?.queryItems ?? []
            XCTAssertEqual(query.first { $0.name == "userId" }?.value, "user-1")
            XCTAssertEqual(query.first { $0.name == "isMissing" }?.value, "false")
            XCTAssertNil(query.first { $0.name == "limit" })
            XCTAssertTrue(request.value(forHTTPHeaderField: "Authorization")?.contains("Token=\"test-token\"") == true)
            return (200, Data(#"{"Items":[{"Id":"s1","Type":"Season","IndexNumber":1},{"Id":"s2","Type":"Season","IndexNumber":2}]}"#.utf8))
        }
        let seasons = try await client.seasons(seriesID: "series-1")
        XCTAssertEqual(seasons.map(\.id), ["s1","s2"])
        await client.close()
    }

    func testEpisodePagesKeepSeasonAndOrderAndCanFetchAllSeasons() async throws {
        var starts: [Int] = []
        let client = try client { request in
            XCTAssertEqual(request.url?.path, "/jellyfin/Shows/series-1/Episodes")
            let query = URLComponents(url: request.url!, resolvingAgainstBaseURL: false)?.queryItems ?? []
            let start = Int(query.first { $0.name == "startIndex" }?.value ?? "-1")!
            starts.append(start)
            XCTAssertEqual(query.first { $0.name == "limit" }?.value, "40")
            XCTAssertEqual(query.first { $0.name == "userId" }?.value, "user-1")
            XCTAssertEqual(query.first { $0.name == "enableUserData" }?.value, "true")
            XCTAssertEqual(query.first { $0.name == "isMissing" }?.value, "false")
            XCTAssertNil(query.first { $0.name == "adjacentTo" })
            XCTAssertNil(query.first { $0.name == "sortBy" }, "Do not reuse catalogue DateCreated sorting")
            if start == 120 { XCTAssertNil(query.first { $0.name == "seasonId" }) }
            else { XCTAssertEqual(query.first { $0.name == "seasonId" }?.value, "s2") }
            let count = max(0, min(40,93-start))
            let object: [String:Any] = ["Items":(start..<(start+count)).map { ["Id":"e\($0)","Type":"Episode","IndexNumber":$0+1,"ParentIndexNumber":2,"UserData":["PlaybackPositionTicks":120000000]] as [String:Any] }, "TotalRecordCount":93]
            return (200, try JSONSerialization.data(withJSONObject: object))
        }
        var pagination = CataloguePagination()
        while pagination.hasMore {
            let page = try await client.episodes(seriesID: "series-1", seasonID: "s2", start: pagination.nextStart)
            pagination.append(page)
        }
        XCTAssertEqual(pagination.items.count, 93)
        XCTAssertEqual(pagination.items.last?.IndexNumber, 93)
        XCTAssertEqual(pagination.items.last?.resumeSeconds, 12)
        _ = try await client.episodes(seriesID: "series-1", seasonID: nil, start: 120)
        XCTAssertEqual(starts, [0,40,80,120])
        await client.close()
    }

    func testEpisodeNavigationRequestsAdjacentEpisodesAcrossTheWholeSeries() async throws {
        let episode = try JSONDecoder().decode(MediaItem.self, from: Data(#"{"Id":"episode-2","Type":"Episode","SeriesId":"series-1"}"#.utf8))
        let client = try client { request in
            XCTAssertEqual(request.url?.path, "/jellyfin/Shows/series-1/Episodes")
            let query = URLComponents(url: request.url!, resolvingAgainstBaseURL: false)?.queryItems ?? []
            XCTAssertEqual(query.first { $0.name == "adjacentTo" }?.value, "episode-2")
            XCTAssertEqual(query.first { $0.name == "userId" }?.value, "user-1")
            XCTAssertEqual(query.first { $0.name == "isMissing" }?.value, "false")
            XCTAssertNil(query.first { $0.name == "seasonId" })
            XCTAssertTrue(request.value(forHTTPHeaderField: "Authorization")?.contains("Token=\"test-token\"") == true)
            return (200, Data(#"{"Items":[{"Id":"episode-1","Type":"Episode"},{"Id":"episode-2","Type":"Episode"},{"Id":"episode-3","Type":"Episode","UserData":{"PlaybackPositionTicks":250000000}}]}"#.utf8))
        }
        let neighbors = try await client.episodeNeighbors(for: episode)
        XCTAssertEqual(neighbors.previous?.id, "episode-1")
        XCTAssertEqual(neighbors.next?.resumeSeconds, 25)
        await client.close()
    }

    func testEpisodeWithMissingSeriesIDLoadsItsDetailsFirst() async throws {
        let episode = try JSONDecoder().decode(MediaItem.self, from: Data(#"{"Id":"episode-2","Type":"Episode"}"#.utf8))
        let client = try client { request in
            if request.url?.path == "/jellyfin/Items/episode-2" {
                return (200, Data(#"{"Id":"episode-2","Type":"Episode","SeriesId":"series-1"}"#.utf8))
            }
            XCTAssertEqual(request.url?.path, "/jellyfin/Shows/series-1/Episodes")
            return (200, Data(#"{"Items":[{"Id":"episode-2","Type":"Episode"}]}"#.utf8))
        }
        let neighbors = try await client.episodeNeighbors(for: episode)
        XCTAssertNil(neighbors.previous); XCTAssertNil(neighbors.next)
        await client.close()
    }

    func testMoviesNeverRequestEpisodeNavigation() async throws {
        let client = try client { _ in XCTFail("Movies must not fetch episode neighbors"); return (500, Data()) }
        let neighbors = try await client.episodeNeighbors(for: item())
        XCTAssertNil(neighbors.previous); XCTAssertNil(neighbors.next)
        await client.close()
    }

    func testSegmentTypeFilterUsesRepeatedQueryParameters() async throws {
        let client = try client { request in
            let query = URLComponents(url: request.url!, resolvingAgainstBaseURL: false)?.queryItems ?? []
            let types = query.filter { $0.name == "includeSegmentTypes" }.compactMap(\.value)
            // Jellyfin binds this as an array, not as one comma-separated enum value.
            guard types == ["Recap", "Intro", "Outro"] else { return (400, Data()) }
            return (200, Data(#"{"Items":[{"Type":"Intro","StartTicks":2555000000,"EndTicks":3130800000}]}"#.utf8))
        }
        let segments = try await client.segments(itemID: "episode-1")
        XCTAssertEqual(segments.count, 1)
        XCTAssertEqual(segments.first?.start, 255.5)
        XCTAssertEqual(segments.first?.end, 313.08)
        XCTAssertEqual(MediaSegment.active(in: segments, at: 259, duration: 3110)?.kind, .intro)
        await client.close()
    }

    func testModernSegmentsUseAuthenticatedRequestAndIgnoreUnsupportedOrInvalidEntries() async throws {
        let client = try client { request in
            XCTAssertEqual(request.url?.path, "/jellyfin/MediaSegments/episode-1")
            XCTAssertEqual(request.httpMethod, "GET")
            XCTAssertTrue(request.value(forHTTPHeaderField: "Authorization")?.contains("Token=\"test-token\"") == true)
            return (200, Data(#"{"Items":[{"Type":"Recap","StartTicks":0,"EndTicks":200000000},{"Type":"Intro","StartTicks":200000000,"EndTicks":650000000},{"Type":"Preview","StartTicks":0,"EndTicks":10000000},{"Type":"Outro","StartTicks":-1,"EndTicks":10},{"Type":"Intro","StartTicks":5}]}"#.utf8))
        }
        let segments = try await client.segments(itemID: "episode-1")
        XCTAssertEqual(segments.map(\.kind), [.recap, .intro])
        XCTAssertEqual(segments.map(\.end), [20, 65])
        await client.close()
    }

    func testUnavailableSegmentsAPIFallsBackToLegacySeconds() async throws {
        let client = try client { request in
            switch request.url?.path {
            case "/jellyfin/MediaSegments/episode-1": return (404, Data())
            case "/jellyfin/Episode/episode-1/Timestamps":
                return (200, Data(#"{"Recap":{"Valid":true,"Start":0,"End":12.5},"Introduction":{"Valid":true,"Start":12.5,"End":50},"Credits":{"Valid":false,"Start":50,"End":100}}"#.utf8))
            default: XCTFail("Unexpected endpoint"); return (500, Data())
            }
        }
        let segments = try await client.segments(itemID: "episode-1")
        XCTAssertEqual(segments.map(\.end), [12.5, 50])
        await client.close()
    }

    func testEmptyModernSegmentsDoNotProbeLegacyPlugin() async throws {
        let client = try client { request in
            XCTAssertEqual(request.url?.path, "/jellyfin/MediaSegments/episode-1")
            return (200, Data(#"{"Items":[]}"#.utf8))
        }
        let segments = try await client.segments(itemID: "episode-1")
        XCTAssertTrue(segments.isEmpty)
        await client.close()
    }

    func testSegmentFailuresDoNotMasqueradeAsMissingAPI() async throws {
        for status in [400, 401, 403, 500] {
            let client = try client { request in
                XCTAssertEqual(request.url?.path, "/jellyfin/MediaSegments/episode-1")
                return (status, Data())
            }
            do {
                _ = try await client.segments(itemID: "episode-1")
                XCTFail("Expected failure")
            } catch { XCTAssertEqual(error as? ApertureError, status == 401 ? .unauthorized : .http(status)) }
            await client.close()
        }
    }

    func testSubtitleDownloadUsesAuthenticationHeaderAndRejectsOtherOrigins() async throws {
        let client = try client { request in
            XCTAssertEqual(request.url?.path, "/jellyfin/subtitles/french.srt")
            XCTAssertNil(request.url?.query)
            XCTAssertTrue(request.value(forHTTPHeaderField: "Authorization")?.contains("Token=\"test-token\"") == true)
            return (200, Data("1\n00:00:00,000 --> 00:00:02,000\nBonjour\n".utf8))
        }
        let subtitle = ExternalSubtitle(id: 5, title: "Français", url: URL(string: "https://example.org/jellyfin/subtitles/french.srt")!, fileExtension: "srt")
        let data = try await client.subtitleData(subtitle)
        XCTAssertTrue(String(decoding: data, as: UTF8.self).contains("Bonjour"))
        let unsafe = ExternalSubtitle(id: 6, title: "Autre", url: URL(string: "https://outside.example/subtitle.srt")!, fileExtension: "srt")
        do {
            _ = try await client.subtitleData(unsafe)
            XCTFail("Expected rejection before sending authentication")
        } catch { XCTAssertEqual(error as? ApertureError, .unsafeURL) }
        await client.close()
    }

    func testExternalSubtitlesAreScopedToServerAndDoNotConfuseStreamIndexWithMPVID() async throws {
        let client = try client { _ in
            (200, Data(#"{"MediaSources":[{"Id":"source-1","SupportsDirectPlay":true,"MediaStreams":[{"Index":6,"Type":"Subtitle","Codec":"subrip","Language":"fra","IsExternal":true},{"Index":8,"Type":"Subtitle","Codec":"ass","IsExternal":true,"DeliveryUrl":"https://outside.example/subtitle.ass"},{"Index":9,"Type":"Subtitle","Codec":"pgssub","IsExternal":true},{"Index":10,"Type":"Subtitle","Codec":"subrip","IsExternal":false}]}],"PlaySessionId":"play-1"}"#.utf8))
        }
        let playback = try await client.prepare(item(), startSeconds: 0)
        XCTAssertEqual(playback.externalSubtitles.map(\.id), [6])
        XCTAssertEqual(playback.externalSubtitles.first?.url.path, "/jellyfin/Videos/film-1/source-1/Subtitles/6/Stream.srt")
        XCTAssertEqual(playback.externalSubtitles.first?.fileExtension, "srt")
        XCTAssertNil(playback.externalSubtitles.first?.url.query)
        await client.close()
    }

    private func transport(reply: @escaping (URLRequest) throws -> (Int, Data)) -> URLSession {
        FixtureProtocol.handler = reply
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [FixtureProtocol.self]
        return URLSession(configuration: config)
    }

    private func client(reply: @escaping (URLRequest) throws -> (Int, Data)) throws -> JellyfinClient {
        let user = try JSONDecoder().decode(JellyfinUser.self, from: Data(#"{"Id":"user-1","Name":"Test"}"#.utf8))
        return JellyfinClient(session: JellyfinSession(server: try ServerAddress("https://example.org/jellyfin"), token: "test-token", user: user, deviceID: "device-1"), transport: transport(reply: reply))
    }
    private func item() throws -> MediaItem {
        try JSONDecoder().decode(MediaItem.self, from: Data(#"{"Id":"film-1","Name":"Test","Type":"Movie"}"#.utf8))
    }

    func testGenresAreScopedToTheSelectedMediaTypeAndUser() async throws {
        let client = try client { request in
            XCTAssertEqual(request.url?.path, "/jellyfin/Genres")
            let query = URLComponents(url: request.url!, resolvingAgainstBaseURL: false)?.queryItems ?? []
            XCTAssertEqual(query.first { $0.name == "userId" }?.value, "user-1")
            XCTAssertEqual(query.first { $0.name == "includeItemTypes" }?.value, "Series")
            return (200, Data(#"{"Items":[{"Id":"g2","Name":"Drame"},{"Id":"g1","Name":"Action"}]}"#.utf8))
        }
        let genres = try await client.genres(types: "Series")
        XCTAssertEqual(genres.map(\.title), ["Action", "Drame"])
        await client.close()
    }

    func testContinuousPagesKeepGenreFilterAndAllGenresRemovesIt() async throws {
        let client = try client { request in
            let query = URLComponents(url: request.url!, resolvingAgainstBaseURL: false)?.queryItems ?? []
            if query.first(where: { $0.name == "startIndex" })?.value == "40" {
                XCTAssertEqual(query.first { $0.name == "genreIds" }?.value, "genre-1")
            } else {
                XCTAssertNil(query.first { $0.name == "genreIds" })
            }
            return (200, Data(#"{"Items":[],"TotalRecordCount":0}"#.utf8))
        }
        _ = try await client.items(types: "Movie", start: 40, genreID: "genre-1")
        _ = try await client.items(types: "Movie")
        await client.close()
    }

    func testQuickConnectAuthorizationUsesAuthenticatedSessionAndBooleanResult() async throws {
        let client = try client { request in
            XCTAssertEqual(request.url?.path, "/jellyfin/QuickConnect/Authorize")
            XCTAssertEqual(request.httpMethod, "POST")
            let query = URLComponents(url: request.url!, resolvingAgainstBaseURL: false)?.queryItems ?? []
            XCTAssertEqual(query.first { $0.name == "code" }?.value, "123456")
            XCTAssertNil(query.first { $0.name == "userId" })
            XCTAssertTrue(request.value(forHTTPHeaderField: "Authorization")?.contains("Token=") == true)
            return (200, Data("false".utf8))
        }
        let authorized = try await client.authorizeQuickConnect(code: "123456")
        XCTAssertFalse(authorized)
        await client.close()
    }

    func testQuickConnectWaitsForAuthorizationBeforeExchangingSecret() async throws {
        let server = try ServerAddress("https://example.org/jellyfin")
        let transport = transport { request in
            XCTAssertEqual(request.url?.path, "/jellyfin/QuickConnect/Connect")
            XCTAssertEqual(request.httpMethod, "GET")
            XCTAssertEqual(URLComponents(url: request.url!, resolvingAgainstBaseURL: false)?.queryItems?.first?.value, "fixture-secret")
            return (200, Data(#"{"Code":"123456","Secret":"fixture-secret","Authenticated":false}"#.utf8))
        }
        let result = try await JellyfinClient.completeQuickConnect(server: server, deviceID: "device-1", secret: "fixture-secret", transport: transport)
        XCTAssertNil(result)
    }

    func testQuickConnectInitiationAndAuthorizedExchange() async throws {
        let server = try ServerAddress("https://example.org/jellyfin")
        var paths = [String]()
        let transport = transport { request in
            let path = request.url!.path
            paths.append(path)
            XCTAssertTrue(request.value(forHTTPHeaderField: "Authorization")?.contains("DeviceId=\"device-1\"") == true)
            XCTAssertFalse(request.value(forHTTPHeaderField: "Authorization")?.contains("Token=") == true)
            if path.hasSuffix("AuthenticateWithQuickConnect") {
                XCTAssertEqual(request.httpMethod, "POST")
                return (200, Data(#"{"AccessToken":"quick-token","User":{"Id":"user-1","Name":"Test"}}"#.utf8))
            }
            XCTAssertEqual(request.httpMethod, path.hasSuffix("Initiate") ? "POST" : "GET")
            return (200, Data(#"{"Code":"123456","Secret":"fixture-secret","Authenticated":true}"#.utf8))
        }
        let request = try await JellyfinClient.beginQuickConnect(server: server, deviceID: "device-1", transport: transport)
        XCTAssertEqual(request.Code, "123456")
        let session = try await JellyfinClient.completeQuickConnect(server: server, deviceID: "device-1", secret: request.Secret, transport: transport)
        XCTAssertEqual(session?.token, "quick-token")
        XCTAssertEqual(paths, ["/jellyfin/QuickConnect/Initiate", "/jellyfin/QuickConnect/Connect", "/jellyfin/Users/AuthenticateWithQuickConnect"])
    }

    func testSignIn403PreservesReasonWithoutCredentials() async throws {
        for body in [#"{"Message":"Session limit reached for Test; password fixture"}"#, "Session limit reached for Test; password fixture"] {
            let transport = transport { _ in (403, Data(body.utf8)) }
            do {
                _ = try await JellyfinClient.authenticate(server: ServerAddress("https://example.org"), username: "Test", password: "fixture", deviceID: "device-1", transport: transport)
                XCTFail("Expected refused sign-in")
            } catch {
                XCTAssertEqual(error as? ApertureError, .signInForbidden("Session limit reached for [masqué]; password [masqué]"))
            }
        }
    }

    func testSignIn403DoesNotDisplayHTML() async throws {
        let transport = transport { _ in (403, Data("<html>private proxy page</html>".utf8)) }
        do {
            _ = try await JellyfinClient.authenticate(server: ServerAddress("https://example.org"), username: "Test", password: "fixture", deviceID: "device-1", transport: transport)
            XCTFail("Expected refused sign-in")
        } catch { XCTAssertEqual(error as? ApertureError, .http(403)) }
    }

    func testPasswordSignInKeepsCredentialsExactAndDoesNotSendAnOldToken() async throws {
        let password = " Fixture+Päss\"word "
        let transport = transport { request in
            XCTAssertEqual(request.url?.path, "/jellyfin/Users/AuthenticateByName")
            let header = try XCTUnwrap(request.value(forHTTPHeaderField: "Authorization"))
            XCTAssertTrue(header.contains("Client=\"Aperture\""))
            XCTAssertFalse(header.contains("Token="))
            XCTAssertNil(request.value(forHTTPHeaderField: "X-Emby-Token"))
            let body: Data
            if let data = request.httpBody { body = data }
            else {
                let stream = try XCTUnwrap(request.httpBodyStream)
                stream.open()
                defer { stream.close() }
                var data = Data(), buffer = [UInt8](repeating: 0, count: 1024)
                while stream.hasBytesAvailable {
                    let count = stream.read(&buffer, maxLength: buffer.count)
                    if count <= 0 { break }
                    data.append(contentsOf: buffer.prefix(count))
                }
                body = data
            }
            let payload = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: String])
            XCTAssertEqual(payload["Username"], "CaseSensitiveUser")
            XCTAssertEqual(payload["Pw"], password)
            return (200, Data(#"{"AccessToken":"new-token","User":{"Id":"user-1","Name":"Test"}}"#.utf8))
        }
        let result = try await JellyfinClient.authenticate(server: ServerAddress("https://example.org/jellyfin"), username: "CaseSensitiveUser", password: password, deviceID: "device-1", transport: transport)
        XCTAssertEqual(result.token, "new-token")
    }

    func testSignIn401DoesNotMasqueradeAsRejectionOfAnExistingSession() async throws {
        let transport = transport { _ in (401, Data()) }
        do {
            _ = try await JellyfinClient.authenticate(server: ServerAddress("https://example.org/jellyfin"), username: "Test", password: "fixture", deviceID: "device-1", transport: transport)
            XCTFail("Expected refused sign-in")
        } catch { XCTAssertEqual(error as? ApertureError, .signInRejected) }
    }

    func testVideoAuthenticationOverridesConflictingSourceHeadersWithoutCommaSplitting() async throws {
        let client = try client { _ in
            (200, Data(#"{"PlaySessionId":"play-1","MediaSources":[{"Id":"source-1","SupportsDirectPlay":true,"RequiredHttpHeaders":{"authorization":"wrong","x-emby-token":"wrong","User-Agent":"Fixture"}}]}"#.utf8))
        }
        let stream = try await client.prepare(item(), startSeconds: 0)
        XCTAssertEqual(stream.headers["Authorization"], "MediaBrowser Token=\"test-token\"")
        XCTAssertEqual(stream.headers["User-Agent"], "Fixture")
        XCTAssertNil(stream.headers["authorization"])
        XCTAssertNil(stream.headers["x-emby-token"])
        XCTAssertFalse(stream.headers["Authorization"]!.contains(","))
        await client.close()
    }

    func testAuthorizationEncodesQuotedAndNonASCIIValues() {
        let header = JellyfinAuthorization.header(deviceID: "fixture-device", token: "a\",b+é\r\n")
        XCTAssertTrue(header.contains("Token=\"a%22%2Cb%2B%C3%A9%0D%0A\""))
        XCTAssertFalse(header.contains("\r"))
        XCTAssertFalse(header.contains("\n"))
        XCTAssertFalse(JellyfinAuthorization.mediaHeader(token: "a,b").contains(","))
    }

    func testLibraryLoadsWhenServerDisablesLegacyTokenHeaders() async throws {
        let client = try client { request in
            guard request.value(forHTTPHeaderField: "Authorization")?.contains("Token=\"test-token\"") == true else {
                return (401, Data())
            }
            return (200, Data(#"{"Items":[{"Id":"film-1","Name":"Film accessible","Type":"Movie"}],"TotalRecordCount":1}"#.utf8))
        }
        let page = try await client.items()
        XCTAssertEqual(page.Items.first?.Name, "Film accessible")
        await client.close()
    }

    func testSavedSessionValidationUsesSupportedTokenHeader() async throws {
        let client = try client { request in
            guard request.value(forHTTPHeaderField: "Authorization")?.contains("Token=\"test-token\"") == true else {
                return (401, Data())
            }
            return (200, Data(#"{"Id":"user-1","Name":"Test"}"#.utf8))
        }
        try await client.validate()
        await client.close()
    }

    func testArtworkLoadsWhenLegacyAuthenticationIsDisabled() async throws {
        let client = try client { request in
            guard request.value(forHTTPHeaderField: "Authorization")?.contains("Token=\"test-token\"") == true else {
                return (401, Data())
            }
            return (200, Data([1, 2, 3]))
        }
        let data = try await client.imageData(XCTUnwrap(URL(string: "https://example.org/jellyfin/Items/film-1/Images/Primary")))
        XCTAssertEqual(data, Data([1, 2, 3]))
        await client.close()
    }

    func testQualityLimitReachesPlaybackNegotiationAndBothDeviceProfileLimits() async throws {
        for quality in PlaybackPreferences.Quality.allCases {
            let client = try client { request in
                var data = request.httpBody ?? Data()
                if data.isEmpty, let stream = request.httpBodyStream {
                    stream.open()
                    defer { stream.close() }
                    var buffer = [UInt8](repeating: 0, count: 4096)
                    while stream.hasBytesAvailable {
                        let count = stream.read(&buffer, maxLength: buffer.count)
                        guard count > 0 else { break }
                        data.append(contentsOf: buffer.prefix(count))
                    }
                }
                let body = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
                let profile = try XCTUnwrap(body["DeviceProfile"] as? [String: Any])
                XCTAssertEqual(body["MaxStreamingBitrate"] as? Int, quality.bitrate)
                XCTAssertEqual(profile["MaxStreamingBitrate"] as? Int, quality.bitrate)
                XCTAssertEqual(profile["MaxStaticBitrate"] as? Int, quality.bitrate)
                XCTAssertEqual(body["MaxWidth"] as? Int, 1920)
                XCTAssertEqual(body["MaxHeight"] as? Int, 1080)
                return (200, Data(#"{"PlaySessionId":"p","MediaSources":[{"Id":"s","SupportsDirectPlay":true}]}"#.utf8))
            }
            var preferences = PlaybackPreferences()
            preferences.quality = quality
            _ = try await client.prepare(item(), startSeconds: 0, preferences: preferences)
            await client.close()
        }
    }

    func testForcedSubtitlesReadAccountLanguageWithoutWritingPreferences() async throws {
        var accountReads = 0
        var playbackCalls = 0
        let client = try client { request in
            if request.url?.path == "/jellyfin/Users/Me" {
                XCTAssertEqual(request.httpMethod, "GET")
                accountReads += 1
                return (200, Data(#"{"Id":"user-1","Configuration":{"SubtitleLanguagePreference":"fra"}}"#.utf8))
            }
            XCTAssertEqual(request.url?.path, "/jellyfin/Items/film-1/PlaybackInfo")
            playbackCalls += 1
            return (200, Data(#"{"PlaySessionId":"p","MediaSources":[{"Id":"s","SupportsDirectPlay":true,"DefaultAudioStreamIndex":1,"MediaStreams":[{"Index":1,"Type":"Audio","Language":"eng"},{"Index":10,"Type":"Subtitle","Language":"fra","IsForced":true},{"Index":12,"Type":"Subtitle","Language":"eng","IsForced":true}]}]}"#.utf8))
        }
        var preferences = PlaybackPreferences()
        preferences.subtitleMode = .forced
        let playback = try await client.prepare(item(), startSeconds: 0, preferences: preferences)
        XCTAssertEqual(accountReads, 1)
        XCTAssertEqual(playbackCalls, 2)
        XCTAssertEqual(playback.subtitleStreamIndex, 10)
        await client.close()
    }

    func testLocalTrackPreferencesRenegotiateUsingJellyfinIndices() async throws {
        var calls = 0
        let client = try client { request in
            calls += 1
            var data = request.httpBody ?? Data()
            if data.isEmpty, let stream = request.httpBodyStream {
                stream.open()
                defer { stream.close() }
                var buffer = [UInt8](repeating: 0, count: 4096)
                while stream.hasBytesAvailable {
                    let count = stream.read(&buffer, maxLength: buffer.count)
                    guard count > 0 else { break }
                    data.append(buffer, count: count)
                }
            }
            let body = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
            if calls == 2 {
                XCTAssertEqual(body["MediaSourceId"] as? String, "s")
                XCTAssertEqual(body["AudioStreamIndex"] as? Int, 7)
                XCTAssertEqual(body["SubtitleStreamIndex"] as? Int, -1)
            }
            return (200, Data(#"{"PlaySessionId":"p","MediaSources":[{"Id":"s","SupportsDirectPlay":false,"TranscodingUrl":"/jellyfin/Videos/film-1/master.m3u8?AudioStreamIndex=7","DefaultAudioStreamIndex":1,"MediaStreams":[{"Index":1,"Type":"Audio","Language":"eng"},{"Index":7,"Type":"Audio","Language":"fra"}]}]}"#.utf8))
        }
        var preferences = PlaybackPreferences()
        preferences.audioLanguage = "fr"
        preferences.subtitleMode = .off
        let playback = try await client.prepare(item(), startSeconds: 0, preferences: preferences)
        XCTAssertEqual(calls, 2)
        XCTAssertEqual(playback.audioStreamIndex, 7)
        XCTAssertEqual(playback.subtitleStreamIndex, -1)
        XCTAssertTrue(playback.url.query?.contains("AudioStreamIndex=7") == true)
        await client.close()
    }

    func testManualTrackSelectionKeepsSourcePositionAndAllMenuChoices() async throws {
        var calls = 0
        let client = try client { request in
            calls += 1
            var data = request.httpBody ?? Data()
            if data.isEmpty, let stream = request.httpBodyStream {
                stream.open()
                defer { stream.close() }
                var buffer = [UInt8](repeating: 0, count: 4096)
                while stream.hasBytesAvailable {
                    let count = stream.read(&buffer, maxLength: buffer.count)
                    guard count > 0 else { break }
                    data.append(buffer, count: count)
                }
            }
            let body = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
            XCTAssertEqual(body["MediaSourceId"] as? String, "s")
            XCTAssertEqual(body["StartTimeTicks"] as? Int64, 125_000_000)
            if calls == 2 {
                XCTAssertEqual(body["AudioStreamIndex"] as? Int, 7)
                XCTAssertEqual(body["SubtitleStreamIndex"] as? Int, -1)
            }
            return (200, Data(#"{"PlaySessionId":"p","MediaSources":[{"Id":"s","SupportsDirectPlay":false,"DefaultAudioStreamIndex":1,"DefaultSubtitleStreamIndex":9,"TranscodingUrl":"/jellyfin/Videos/film-1/master.m3u8?AudioStreamIndex=7","MediaStreams":[{"Index":1,"Type":"Audio","Language":"fra"},{"Index":7,"Type":"Audio","Language":"eng"},{"Index":9,"Type":"Subtitle","Language":"fra","Codec":"subrip","IsExternal":false,"DeliveryMethod":"External"},{"Index":12,"Type":"Subtitle","Language":"eng","Codec":"pgssub","DeliveryMethod":"Encode"}]}]}"#.utf8))
        }
        var preferences = PlaybackPreferences()
        preferences.audioLanguage = "fr"
        let result = try await client.prepare(item(), startSeconds: 12.5, preferences: preferences,
            mediaSourceID: "s", audioStreamIndex: 7, subtitleStreamIndex: -1)
        XCTAssertEqual(calls, 2)
        XCTAssertEqual(result.mediaStreams.filter { $0.Type == "Audio" }.count, 2)
        XCTAssertEqual(result.mediaStreams.filter { $0.Type == "Subtitle" }.count, 2)
        XCTAssertEqual(result.audioStreamIndex, 7)
        XCTAssertEqual(result.subtitleStreamIndex, -1)
        XCTAssertFalse(result.subtitleIsBurnedIn)
        XCTAssertEqual(result.externalSubtitles.first?.id, 9)
        XCTAssertEqual(result.externalSubtitles.first?.url.path, "/jellyfin/Videos/film-1/s/Subtitles/9/Stream.srt")
        await client.close()
    }

    func testManualSelectionKeepsBitmapSubtitleAndRejectsDifferentSource() async throws {
        let client = try client { _ in
            (200, Data(#"{"PlaySessionId":"p","MediaSources":[{"Id":"s","SupportsDirectPlay":false,"TranscodingUrl":"/jellyfin/Videos/film-1/master.m3u8?SubtitleStreamIndex=12&SubtitleMethod=Encode","MediaStreams":[{"Index":12,"Type":"Subtitle","Codec":"pgssub","DeliveryMethod":"Encode"}]}]}"#.utf8))
        }
        let result = try await client.prepare(item(), startSeconds: 0, mediaSourceID: "s", subtitleStreamIndex: 12)
        XCTAssertTrue(result.subtitleIsBurnedIn)
        XCTAssertEqual(result.subtitleStreamIndex, 12)
        XCTAssertTrue(result.externalSubtitles.isEmpty)
        do {
            _ = try await client.prepare(item(), startSeconds: 0, mediaSourceID: "different-source", audioStreamIndex: 7)
            XCTFail("Must not apply track indices to another media source")
        } catch { XCTAssertEqual(error as? ApertureError, .incompatibleMedia) }
        await client.close()
    }

    func testDirectPlayUsesHeaderAuthenticationAndRetainsSessionIdentity() async throws {
        let client = try client { request in
            XCTAssertEqual(request.url?.path, "/jellyfin/Items/film-1/PlaybackInfo")
            XCTAssertEqual(request.httpMethod, "POST")
            XCTAssertTrue(request.value(forHTTPHeaderField: "Authorization")?.contains("Token=\"test-token\"") == true)
            XCTAssertNil(request.value(forHTTPHeaderField: "X-Emby-Token"))
            return (200, Data(#"{"PlaySessionId":"play-1","MediaSources":[{"Id":"source-1","SupportsDirectPlay":true}]}"#.utf8))
        }
        let result = try await client.prepare(item(), startSeconds: 12.5)
        XCTAssertEqual(result.method, "DirectPlay")
        XCTAssertEqual(result.playSessionID, "play-1")
        XCTAssertEqual(result.url.path, "/jellyfin/Videos/film-1/stream")
        XCTAssertFalse(result.url.absoluteString.contains("test-token"))
        XCTAssertEqual(result.headers["Authorization"], "MediaBrowser Token=\"test-token\"")
        XCTAssertNil(result.headers["X-Emby-Token"])
        await client.close()
    }

    func testTranscodeRetainsServerNegotiatedParameters() async throws {
        let client = try client { _ in
            (200, Data(#"{"PlaySessionId":"p","MediaSources":[{"Id":"s","SupportsDirectPlay":false,"TranscodingUrl":"/jellyfin/Videos/film-1/master.m3u8?AudioStreamIndex=3&SubtitleMethod=Encode"}]}"#.utf8))
        }
        let result = try await client.prepare(item(), startSeconds: 0)
        XCTAssertEqual(result.method, "Transcode")
        XCTAssertEqual(URLComponents(url: result.url, resolvingAgainstBaseURL: false)?.queryItems?.first?.value, "3")
        await client.close()
    }

    func testNegotiationRefusalIsSurfacedBeforeOpeningDecoder() async throws {
        let client = try client { _ in (200, Data(#"{"ErrorCode":"NoCompatibleStream","MediaSources":[]}"#.utf8)) }
        do { _ = try await client.prepare(item(), startSeconds: 0); XCTFail("Expected refusal") }
        catch { XCTAssertEqual(error as? ApertureError, .incompatibleMedia) }
        await client.close()
    }

    func testExternalTranscodeDoesNotReceiveCredentials() async throws {
        let client = try client { _ in
            (200, Data(#"{"PlaySessionId":"p","MediaSources":[{"Id":"s","TranscodingUrl":"https://elsewhere.test/stream"}]}"#.utf8))
        }
        do { _ = try await client.prepare(item(), startSeconds: 0); XCTFail("Expected URL refusal") }
        catch { XCTAssertEqual(error as? ApertureError, .unsafeURL) }
        await client.close()
    }

    func testAuthenticated401RemainsDifferentFromServerFailure() async throws {
        let client = try client { _ in (401, Data()) }
        do { try await client.validate(); XCTFail("Expected unauthorized") }
        catch { XCTAssertEqual(error as? ApertureError, .unauthorized) }
        await client.close()
    }
    func testQuickConnectRejectsInvalidInitiationAndServerRefusal() async throws {
        for (status, body) in [(200, #"{"Code":"","Secret":"fixture-secret","Authenticated":false}"#),
                               (403, #"{"Message":"Quick Connect disabled"}"#)] {
            let transport = transport { _ in (status, Data(body.utf8)) }
            do {
                _ = try await JellyfinClient.beginQuickConnect(server: ServerAddress("https://example.org"), deviceID: "device-1", transport: transport)
                XCTFail("Expected refused or invalid initiation")
            } catch { XCTAssertEqual(error as? ApertureError, status == 200 ? .invalidResponse : .http(status)) }
        }
    }

    func testQuickConnectAuthorizationConfirmsTrueResult() async throws {
        let client = try client { _ in (200, Data("true".utf8)) }
        let result = try await client.authorizeQuickConnect(code: "654321")
        XCTAssertTrue(result)
        await client.close()
    }

    func testSignIn403RejectsHTMLInsideJSONAndOversizedBody() async throws {
        for body in [#"{"Message":"<html>private proxy page</html>"}"#, String(repeating: "a", count: 16_385)] {
            let transport = transport { _ in (403, Data(body.utf8)) }
            do {
                _ = try await JellyfinClient.authenticate(server: ServerAddress("https://example.org"), username: "Test", password: "fixture", deviceID: "device-1", transport: transport)
                XCTFail("Expected refused sign-in")
            } catch { XCTAssertEqual(error as? ApertureError, .http(403)) }
        }
    }

}

extension JellyfinClientTests {
    func testDownloadRequiresFreshExplicitPermission() async throws {
        let item = try JSONDecoder().decode(MediaItem.self, from: Data(#"{"Id":"film-1","Type":"Movie"}"#.utf8))
        for policy in [#"{"EnableContentDownloading":false}"#, "{}", "null"] {
            let client = try client { request in
                XCTAssertEqual(request.url?.path, "/jellyfin/Users/Me")
                return (200, Data("{\"Id\":\"user-1\",\"Policy\":\(policy)}".utf8))
            }
            do { _ = try await client.downloadRequest(for: item); XCTFail("Expected denial") }
            catch {
                if policy.contains("false") { XCTAssertTrue(error is DownloadPermission) }
                else { XCTAssertEqual(error as? ApertureError, .invalidResponse) }
            }
            await client.close()
        }
        let client = try client { _ in (200, Data(#"{"Id":"user-1","Policy":{"EnableContentDownloading":true}}"#.utf8)) }
        let request = try await client.downloadRequest(for: item)
        XCTAssertEqual(request.url?.path, "/jellyfin/Items/film-1/Download")
        XCTAssertNotNil(request.value(forHTTPHeaderField: "Authorization"))
        XCTAssertNil(request.url?.query)
        await client.close()
    }
    func testDownloadNetworkFailureIsNotPermissionDenial() async throws {
        let client = try client { _ in throw URLError(.notConnectedToInternet) }
        let episode = try JSONDecoder().decode(MediaItem.self, from: Data(#"{"Id":"ep-1","Type":"Episode"}"#.utf8))
        do { _ = try await client.downloadRequest(for: episode); XCTFail("Expected network failure") }
        catch { XCTAssertTrue(error is URLError); XCTAssertFalse(error is DownloadPermission) }
        await client.close()
    }
    #if false // Découverte automatique retirée, comme son implémentation.
    func testDiscoveryValidatesAddressesAndDeduplicatesCanonicalURL() throws {
        let first = try XCTUnwrap(DiscoveredServer.parse(Data(#"{"Name":"Lab","Address":"http://LOCALHOST:8096/"}"#.utf8)))
        let second = try XCTUnwrap(DiscoveredServer.parse(Data(#"{"Name":"Lab","Address":"http://localhost:8096"}"#.utf8)))
        XCTAssertEqual(first.id, second.id)
        XCTAssertEqual(first.name, "Lab")
        for payload in [#"{"Address":"file:///tmp/x"}"#, #"{"Address":"http://user:password@localhost"}"#, "invalid", #"{"Name":"Lab"}"#] {
            XCTAssertNil(DiscoveredServer.parse(Data(payload.utf8)))
        }
    }
    #endif
}
