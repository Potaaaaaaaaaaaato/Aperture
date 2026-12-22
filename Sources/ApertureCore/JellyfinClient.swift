import Foundation

/// Refuses cross-origin/path redirects before forwarding authentication headers.
private final class ServerRedirectPolicy: NSObject, URLSessionTaskDelegate, @unchecked Sendable {
    let server: ServerAddress
    init(server: ServerAddress) { self.server = server }
    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest,
                    completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(request.url.map(server.contains) == true ? request : nil)
    }
}

public actor JellyfinClient {
    public let session: JellyfinSession
    private let transport: URLSession

    public init(session: JellyfinSession, transport injectedTransport: URLSession? = nil) {
        self.session = session
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 20
        config.timeoutIntervalForResource = 45
        config.httpMaximumConnectionsPerHost = 4
        transport = injectedTransport ?? URLSession(configuration: config, delegate: ServerRedirectPolicy(server: session.server), delegateQueue: nil)
    }

    public static func authenticate(server: ServerAddress, username: String, password: String, deviceID: String, transport injectedTransport: URLSession? = nil) async throws -> JellyfinSession {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 20
        let transport = injectedTransport ?? URLSession(configuration: config, delegate: ServerRedirectPolicy(server: server), delegateQueue: nil)
        defer { transport.finishTasksAndInvalidate() }
        var request = URLRequest(url: try server.endpoint("Users/AuthenticateByName"))
        request.httpMethod = "POST"
        request.setValue(JellyfinAuthorization.header(deviceID: deviceID), forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: ["Username": username, "Pw": password])
        let (data, response) = try await transport.data(for: request)
        if (response as? HTTPURLResponse)?.statusCode == 403,
           let reason = signInFailureReason(data, username: username, password: password) {
            throw ApertureError.signInForbidden(reason)
        }
        do { try check(response) }
        catch ApertureError.unauthorized { throw ApertureError.signInRejected }
        let result = try JSONDecoder().decode(AuthenticationResult.self, from: data)
        guard let token = result.AccessToken, !token.isEmpty, let user = result.User, !user.Id.isEmpty else { throw ApertureError.invalidResponse }
        return JellyfinSession(server: server, token: token, user: user, deviceID: deviceID)
    }

    public struct QuickConnectRequest: Decodable, Sendable {
        public let Code: String
        public let Secret: String
        public let Authenticated: Bool
    }

    public static func beginQuickConnect(server: ServerAddress, deviceID: String, transport: URLSession? = nil) async throws -> QuickConnectRequest {
        let data = try await quickConnectRequest(server: server, deviceID: deviceID, path: "QuickConnect/Initiate", body: [:], transport: transport)
        let result = try JSONDecoder().decode(QuickConnectRequest.self, from: data)
        guard !result.Code.isEmpty, !result.Secret.isEmpty else { throw ApertureError.invalidResponse }
        return result
    }

    public static func completeQuickConnect(server: ServerAddress, deviceID: String, secret: String, transport: URLSession? = nil) async throws -> JellyfinSession? {
        let stateData = try await quickConnectRequest(server: server, deviceID: deviceID, path: "QuickConnect/Connect", query: [URLQueryItem(name: "secret", value: secret)], transport: transport)
        let state = try JSONDecoder().decode(QuickConnectRequest.self, from: stateData)
        guard state.Authenticated else { return nil }
        let data = try await quickConnectRequest(server: server, deviceID: deviceID, path: "Users/AuthenticateWithQuickConnect", body: ["Secret": secret], transport: transport)
        let result = try JSONDecoder().decode(AuthenticationResult.self, from: data)
        guard let token = result.AccessToken, !token.isEmpty, let user = result.User, !user.Id.isEmpty else { throw ApertureError.invalidResponse }
        return JellyfinSession(server: server, token: token, user: user, deviceID: deviceID)
    }

    private static func quickConnectRequest(server: ServerAddress, deviceID: String, path: String, query: [URLQueryItem] = [], body: [String: String]? = nil, transport injectedTransport: URLSession?) async throws -> Data {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 20
        let transport = injectedTransport ?? URLSession(configuration: config, delegate: ServerRedirectPolicy(server: server), delegateQueue: nil)
        defer { if injectedTransport == nil { transport.finishTasksAndInvalidate() } }
        var request = URLRequest(url: try server.endpoint(path, query: query))
        request.setValue(JellyfinAuthorization.header(deviceID: deviceID), forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let body {
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
        }
        let (data, response) = try await transport.data(for: request)
        try check(response)
        return data
    }

    // Display only the server's short error message, never a payload, HTML page or credentials.
    private static func signInFailureReason(_ data: Data, username: String, password: String) -> String? {
        guard data.count <= 16_384 else { return nil }
        let message: String
        if let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            guard let value = (object["Message"] ?? object["message"] ?? object["detail"] ?? object["title"]) as? String else { return nil }
            message = value
        } else {
            guard let value = String(data: data, encoding: .utf8),
                  !value.contains("<"), !value.contains("{") else { return nil }
            message = value
        }
        guard !message.contains("<"), !message.contains("{") else { return nil }
        var safe = message
        for credential in [password, username] where !credential.isEmpty {
            safe = safe.replacingOccurrences(of: credential, with: "[masqué]", options: .caseInsensitive)
        }
        safe = DiagnosticRedactor.redact(safe)
        safe = safe.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }.joined(separator: " ")
        return safe.isEmpty ? nil : String(safe.prefix(600))
    }

    #if !os(tvOS)
    public func downloadRequest(for item: MediaItem) async throws -> URLRequest {
        guard item.Type == "Movie" || item.Type == "Episode" else { throw ApertureError.incompatibleMedia }
        let user: JellyfinUser = try await get("Users/Me")
        guard let allowed = user.Policy?.EnableContentDownloading else { throw ApertureError.invalidResponse }
        guard allowed else { throw DownloadPermission.denied }
        var request = URLRequest(url: try session.server.endpoint("Items/\(item.id)/Download"))
        request.setValue(JellyfinAuthorization.header(deviceID: session.deviceID, token: session.token), forHTTPHeaderField: "Authorization")
        return request
    }

    #endif

    public func validate() async throws { let _: JellyfinUser = try await get("Users/Me") }
    public func seasons(seriesID: String) async throws -> [MediaItem] {
        let page: ItemPage = try await get("Shows/\(seriesID)/Seasons", query: [
            q("userId", session.user.Id), q("isMissing", "false"),
            q("enableImages", "false"), q("enableUserData", "false")
        ])
        return page.Items
    }

    public func episodes(seriesID: String, seasonID: String?, start: Int = 0) async throws -> ItemPage {
        var query = [q("userId", session.user.Id), q("isMissing", "false"),
                     q("startIndex", String(max(0, start))), q("limit", "40"),
                     q("enableImages", "false"), q("enableUserData", "true")]
        if let seasonID { query.append(q("seasonId", seasonID)) }
        // The dedicated endpoint keeps Jellyfin's episode order, rather than DateCreated.
        return try await get("Shows/\(seriesID)/Episodes", query: query)
    }

    public func episodeNeighbors(for episode: MediaItem) async throws -> EpisodeNeighbors {
        guard episode.Type == "Episode" else { return EpisodeNeighbors(currentID: episode.id, seriesID: "", items: []) }
        let complete: MediaItem
        if episode.SeriesId == nil { complete = try await item(episode.id) } else { complete = episode }
        guard let seriesID = complete.SeriesId, !seriesID.isEmpty else {
            return EpisodeNeighbors(currentID: episode.id, seriesID: "", items: [])
        }
        let page: ItemPage = try await get("Shows/\(seriesID)/Episodes", query: [
            q("userId", session.user.Id), q("adjacentTo", episode.id), q("isMissing", "false"),
            q("enableImages", "false"), q("enableUserData", "true")
        ])
        return EpisodeNeighbors(currentID: episode.id, seriesID: seriesID, items: page.Items)
    }
    public func segments(itemID: String) async throws -> [MediaSegment] {
        do {
            let page: MediaSegmentPage = try await get("MediaSegments/\(itemID)",
                // OpenAPI form/explode array: a comma-separated enum value is rejected (HTTP 400).
                query: [q("includeSegmentTypes", "Recap"), q("includeSegmentTypes", "Intro"), q("includeSegmentTypes", "Outro")])
            return (page.Items ?? []).compactMap(\.segment)
        } catch ApertureError.http(let code) where code == 404 || code == 501 {
            // Only an absent API justifies querying the older Intro Skipper endpoint.
            do {
                let legacy: LegacyMediaSegments = try await get("Episode/\(itemID)/Timestamps")
                return legacy.segments
            } catch ApertureError.http(let code) where code == 404 || code == 501 { return [] }
        }
    }
    public func libraries() async throws -> [MediaItem] {
        let page: ItemPage = try await get("UserViews", query: [q("userId", session.user.Id)])
        return page.Items.filter { ["movies", "tvshows"].contains($0.CollectionType ?? "") }
    }
    public func resume() async throws -> [MediaItem] {
        let page: ItemPage = try await get("UserItems/Resume", query: [q("userId", session.user.Id), q("limit", "12"), q("mediaTypes", "Video")])
        return page.Items
    }
    public func genres(types: String) async throws -> [MediaItem] {
        let page: ItemPage = try await get("Genres", query: [q("userId", session.user.Id), q("includeItemTypes", types)])
        return page.Items.sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    }

    public func items(parentID: String? = nil, types: String = "Movie,Series", start: Int = 0, search: String? = nil, genreID: String? = nil, favoritesOnly: Bool = false) async throws -> ItemPage {
        var query = [q("userId", session.user.Id), q("includeItemTypes", types), q("recursive", "true"),
                     q("startIndex", String(start)), q("limit", "40"),
                     q("sortBy", search == nil && !favoritesOnly ? "DateCreated,SortName" : "SortName"), q("sortOrder", search == nil && !favoritesOnly ? "Descending" : "Ascending")]
        if let parentID { query.append(q("parentId", parentID)) }
        if let search { query.append(q("searchTerm", search)) }
        if let genreID { query.append(q("genreIds", genreID)) }
        if favoritesOnly { query.append(q("isFavorite", "true")); query.append(q("enableUserData", "true")) }
        return try await get("Items", query: query)
    }
    public func setFavorite(itemID: String, favorite: Bool) async throws -> Bool {
        let data = try await send("UserFavoriteItems/\(itemID)", method: favorite ? "POST" : "DELETE",
                                  query: [q("userId", session.user.Id)])
        let result = try JSONDecoder().decode(MediaItem.ItemUserData.self, from: data)
        guard result.IsFavorite == favorite else { throw ApertureError.invalidResponse }
        return favorite
    }
    public func setPlayed(itemID: String, played: Bool) async throws -> Bool {
        let data = try await send("UserPlayedItems/\(itemID)", method: played ? "POST" : "DELETE",
                                  query: [q("userId", session.user.Id)])
        let result = try JSONDecoder().decode(MediaItem.ItemUserData.self, from: data)
        guard result.Played == played else { throw ApertureError.invalidResponse }
        return played
    }
    public func item(_ id: String) async throws -> MediaItem { try await get("Items/\(id)", query: [q("userId", session.user.Id)]) }

    public func imageURL(_ item: MediaItem, width: Int, backdrop: Bool = false) throws -> URL? {
        let type = backdrop ? "Backdrop/0" : "Primary"
        let tag = backdrop ? item.BackdropImageTags?.first : item.ImageTags?["Primary"]
        guard let tag else { return nil }
        return try session.server.endpoint("Items/\(item.Id)/Images/\(type)", query: [q("tag", tag), q("maxWidth", String(min(width, 1920))), q("quality", "85")])
    }

    public func imageData(_ url: URL) async throws -> Data {
        guard session.server.contains(url) else { throw ApertureError.unsafeURL }
        var request = URLRequest(url: url)
        request.setValue(JellyfinAuthorization.header(deviceID: session.deviceID, token: session.token), forHTTPHeaderField: "Authorization")
        let (data, response) = try await transport.data(for: request)
        try Self.check(response)
        guard data.count <= 12 * 1024 * 1024 else { throw ApertureError.invalidResponse }
        return data
    }

    public func prepare(_ item: MediaItem, startSeconds: Double, preferences: PlaybackPreferences = PlaybackPreferences(), mediaSourceID: String? = nil, audioStreamIndex: Int? = nil, subtitleStreamIndex: Int? = nil) async throws -> PreparedPlayback {
        var resolvedPreferences = preferences
        if subtitleStreamIndex == nil && preferences.subtitleLanguage.isEmpty && [.forced, .on].contains(preferences.subtitleMode) {
            // Reading account preferences never writes to the server; optional metadata can fail safely.
            if let user: JellyfinUser = try? await get("Users/Me"),
               let language = user.Configuration?.SubtitleLanguagePreference, !language.isEmpty {
                resolvedPreferences.subtitleLanguage = language
            }
        }
        var body: [String: Any] = ["UserId": session.user.Id, "DeviceProfile": PlaybackProfile.current(maxBitrate: preferences.quality.bitrate),
            "StartTimeTicks": MediaTime.ticks(seconds: startSeconds), "IsPlayback": true,
            "MaxStreamingBitrate": preferences.quality.bitrate, "MaxWidth": 1920, "MaxHeight": 1080,
            "EnableDirectPlay": true, "EnableDirectStream": true, "EnableTranscoding": true]
        if let mediaSourceID { body["MediaSourceId"] = mediaSourceID }
        var data = try await send("Items/\(item.Id)/PlaybackInfo", body: body)
        var result = try JSONDecoder().decode(PlaybackInfo.self, from: data)
        func selectedSource(_ info: PlaybackInfo) -> MediaSource? {
            if let mediaSourceID { return info.MediaSources?.first { $0.Id == mediaSourceID } }
            return info.MediaSources?.first
        }
        var audioIndex: Int?
        var subtitleIndex: Int?
        if let source = selectedSource(result) {
            audioIndex = audioStreamIndex ?? preferences.audioIndex(in: source)
            subtitleIndex = subtitleStreamIndex ?? resolvedPreferences.subtitleIndex(in: source)
            if audioStreamIndex != nil || subtitleStreamIndex != nil || !preferences.audioLanguage.isEmpty || preferences.subtitleMode != .server {
                body["MediaSourceId"] = source.Id
                body["AudioStreamIndex"] = audioIndex
                if subtitleStreamIndex != nil || preferences.subtitleMode != .server {
                    body["SubtitleStreamIndex"] = subtitleIndex
                }
                // Negotiate before opening the stream: a transcode may contain only one audio track.
                data = try await send("Items/\(item.Id)/PlaybackInfo", body: body)
                result = try JSONDecoder().decode(PlaybackInfo.self, from: data)
                if audioStreamIndex == nil && preferences.audioLanguage.isEmpty { audioIndex = selectedSource(result)?.DefaultAudioStreamIndex }
                if subtitleStreamIndex == nil && preferences.subtitleMode == .server {
                    subtitleIndex = selectedSource(result)?.DefaultSubtitleStreamIndex ?? -1
                }
            }
        }
        guard let source = selectedSource(result), let sourceID = source.Id,
              let sessionID = result.PlaySessionId else { throw ApertureError.incompatibleMedia }
        let url: URL
        let method: String
        if source.SupportsDirectPlay == true {
            url = try session.server.endpoint("Videos/\(item.Id)/stream", query: [q("Static", "true"), q("MediaSourceId", sourceID), q("PlaySessionId", sessionID), q("DeviceId", session.deviceID)])
            method = "DirectPlay"
        } else if let supplied = source.TranscodingUrl {
            url = try session.server.streamURL(supplied)
            method = source.SupportsDirectStream == true ? "DirectStream" : "Transcode"
        } else { throw ApertureError.incompatibleMedia }
        // Do not let source headers replace Jellyfin authentication.
        let authenticationHeaders = Set(["authorization", "x-emby-token", "x-mediabrowser-token", "x-emby-authorization"])
        var headers = (source.RequiredHttpHeaders ?? [:]).filter { !authenticationHeaders.contains($0.key.lowercased()) }
        headers["Authorization"] = JellyfinAuthorization.mediaHeader(token: session.token)
        var playback = PreparedPlayback(url: url, headers: headers, item: item, mediaSourceID: sourceID, playSessionID: sessionID, method: method)
        playback.mediaStreams = source.MediaStreams ?? []
        playback.audioStreamIndex = audioIndex
        playback.subtitleStreamIndex = subtitleIndex
        playback.subtitleIsBurnedIn = method != "DirectPlay" && source.MediaStreams?.contains(where: {
            $0.Type == "Subtitle" && $0.Index == subtitleIndex && $0.DeliveryMethod == "Encode"
        }) == true
        playback.externalSubtitles = (source.MediaStreams ?? []).compactMap { stream in
            guard stream.Type == "Subtitle", (stream.IsExternal == true || stream.DeliveryMethod == "External"),
                  let index = stream.Index else { return nil }
            // Text sidecars can be downloaded independently, without a new video transcode.
            let extensions = ["srt": "srt", "subrip": "srt", "ass": "ass", "ssa": "ssa", "vtt": "vtt", "webvtt": "vtt"]
            guard let ext = extensions[stream.Codec?.lowercased() ?? ""] else { return nil }
            let subtitleURL: URL
            if let supplied = stream.DeliveryUrl {
                guard let safe = try? session.server.streamURL(supplied) else { return nil }
                subtitleURL = safe
            } else {
                guard let safe = try? session.server.endpoint("Videos/\(item.Id)/\(sourceID)/Subtitles/\(index)/Stream.\(ext)") else { return nil }
                subtitleURL = safe
            }
            return ExternalSubtitle(id: index, title: stream.DisplayTitle ?? PlaybackTrack.languageName(stream.Language) ?? "Sous-titres \(index)", url: subtitleURL, fileExtension: ext)
        }
        return playback
    }

    public func subtitleData(_ subtitle: ExternalSubtitle) async throws -> Data {
        guard session.server.contains(subtitle.url) else { throw ApertureError.unsafeURL }
        var request = URLRequest(url: subtitle.url)
        request.setValue(JellyfinAuthorization.header(deviceID: session.deviceID, token: session.token), forHTTPHeaderField: "Authorization")
        // Stream with a hard bound; no unbounded subtitle allocation or authenticated mpv redirect.
        let (bytes, response) = try await transport.bytes(for: request)
        try Self.check(response)
        let limit = 8 * 1024 * 1024
        guard response.expectedContentLength <= limit else { throw ApertureError.invalidResponse }
        var data = Data()
        for try await byte in bytes {
            guard data.count < limit else { throw ApertureError.invalidResponse }
            data.append(byte)
        }
        return data
    }

    public func report(_ kind: String, playback: PreparedPlayback, seconds: Double, paused: Bool) async throws {
        guard ["", "/Progress", "/Stopped"].contains(kind) else { throw ApertureError.invalidResponse }
        _ = try await send("Sessions/Playing" + kind, body: [
            "ItemId": playback.item.Id, "MediaSourceId": playback.mediaSourceID,
            "PlaySessionId": playback.playSessionID, "PositionTicks": MediaTime.ticks(seconds: seconds),
            "IsPaused": paused, "CanSeek": true, "PlayMethod": playback.method
        ])
    }

    public func close() { transport.invalidateAndCancel() }

    public func stopEncoding(_ playback: PreparedPlayback) async throws {
        guard playback.method != "DirectPlay" else { return }
        _ = try await send("Videos/ActiveEncodings", method: "DELETE", query: [q("deviceId", session.deviceID), q("playSessionId", playback.playSessionID)])
    }

    public func authorizeQuickConnect(code: String) async throws -> Bool {
        let data = try await send("QuickConnect/Authorize", query: [q("code", code)])
        return try JSONDecoder().decode(Bool.self, from: data)
    }

    private func get<T: Decodable>(_ path: String, query: [URLQueryItem] = []) async throws -> T {
        let data = try await send(path, method: "GET", query: query)
        return try JSONDecoder().decode(T.self, from: data)
    }
    private func send(_ path: String, method: String = "POST", query: [URLQueryItem] = [], body: [String: Any]? = nil) async throws -> Data {
        var request = URLRequest(url: try session.server.endpoint(path, query: query))
        request.httpMethod = method
        request.timeoutInterval = path.hasPrefix("Sessions/") ? 15 : 20
        request.setValue(JellyfinAuthorization.header(deviceID: session.deviceID, token: session.token), forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let body {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
        }
        let (data, response) = try await transport.data(for: request)
        try Self.check(response)
        return data
    }
    private static func check(_ response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse else { throw ApertureError.invalidResponse }
        if http.statusCode == 401 { throw ApertureError.unauthorized }
        guard (200...299).contains(http.statusCode) else { throw ApertureError.http(http.statusCode) }
    }
    private func q(_ name: String, _ value: String) -> URLQueryItem { URLQueryItem(name: name, value: value) }
}
