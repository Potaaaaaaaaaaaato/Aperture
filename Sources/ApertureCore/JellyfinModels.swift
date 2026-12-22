import Foundation

public struct JellyfinUser: Codable, Sendable {
    public let Id: String
    public let Name: String?
    public let Configuration: UserConfiguration?
    public let Policy: UserPolicy?
}

public struct UserConfiguration: Codable, Sendable {
    public let SubtitleLanguagePreference: String?
}

public struct AuthenticationResult: Decodable, Sendable {
    public let AccessToken: String?
    public let User: JellyfinUser?
}

public struct JellyfinSession: Codable, Sendable {
    public let server: ServerAddress
    public let token: String
    public let user: JellyfinUser
    public let deviceID: String

    public init(server: ServerAddress, token: String, user: JellyfinUser, deviceID: String) {
        self.server = server; self.token = token; self.user = user; self.deviceID = deviceID
    }
}

public struct ItemPage: Decodable, Sendable {
    public let Items: [MediaItem]
    public let TotalRecordCount: Int?
}

public struct MediaItem: Codable, Identifiable, Hashable, Sendable {
    public let Id: String
    public let Name: String?
    public let `Type`: String?
    public let Overview: String?
    public let ProductionYear: Int?
    public let OfficialRating: String?
    public let RunTimeTicks: Int64?
    public let CollectionType: String?
    public let SeriesId: String?
    public let SeasonId: String?
    public let IndexNumber: Int?
    public let ParentIndexNumber: Int?
    public let IndexNumberEnd: Int?
    public let ImageTags: [String: String]?
    public let BackdropImageTags: [String]?
    public let UserData: ItemUserData?
    public var id: String { Id }
    public var title: String { Name ?? "Sans titre" }
    public var resumeSeconds: Double { Double(UserData?.PlaybackPositionTicks ?? 0) / 10_000_000 }
    public var isFavorite: Bool { UserData?.IsFavorite ?? false }
    public var seasonTitle: String {
        if let name = Name?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty { return name }
        if IndexNumber == 0 { return "Épisodes spéciaux" }
        return IndexNumber.map { "Saison \($0)" } ?? "Saison"
    }
    public var episodeTitle: String {
        guard let number = IndexNumber else { return title }
        let prefix: String
        if let end = IndexNumberEnd, end > number { prefix = "Épisodes \(number)–\(end)" }
        else { prefix = "Épisode \(number)" }
        guard let name = Name?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty else { return prefix }
        if name.localizedCaseInsensitiveCompare(prefix) == .orderedSame { return name }
        return "\(prefix) — \(name)"
    }

    public struct ItemUserData: Codable, Hashable, Sendable {
        public let PlaybackPositionTicks: Int64?
        public let PlayedPercentage: Double?
        public let Played: Bool?
        public let IsFavorite: Bool?
    }
}

public struct PlaybackInfo: Decodable, Sendable {
    public let MediaSources: [MediaSource]?
    public let PlaySessionId: String?
    public let ErrorCode: String?
}

public struct MediaSource: Decodable, Sendable {
    public let DefaultAudioStreamIndex: Int?
    public let DefaultSubtitleStreamIndex: Int?
    public let Id: String?
    public let Container: String?
    public let SupportsDirectPlay: Bool?
    public let SupportsDirectStream: Bool?
    public let TranscodingUrl: String?
    public let RequiredHttpHeaders: [String: String]?
    public let MediaStreams: [MediaStream]?
}

public struct MediaStream: Decodable, Sendable, Identifiable {
    public var id: Int { Index ?? -1 }
    public var label: String { DisplayTitle ?? PlaybackTrack.languageName(Language) ?? "Piste \(id)" }
    public let Index: Int?
    public let `Type`: String?
    public let Codec: String?
    public let Language: String?
    public let DisplayTitle: String?
    public let IsExternal: Bool?
    public let IsForced: Bool?
    public let IsTextSubtitleStream: Bool?
    public let DeliveryUrl: String?
    public let DeliveryMethod: String?
}

public struct PreparedPlayback: Sendable {
    public let url: URL
    public let headers: [String: String]
    public let item: MediaItem
    public let mediaSourceID: String
    public let playSessionID: String
    public let method: String
    public var mediaStreams: [MediaStream] = []
    public var externalSubtitles: [ExternalSubtitle] = []
    public var audioStreamIndex: Int?
    public var subtitleStreamIndex: Int?
    public var subtitleIsBurnedIn = false
}

public struct ExternalSubtitle: Identifiable, Sendable {
    public let id: Int
    public let title: String
    public let url: URL
    public let fileExtension: String
}

public enum MediaTime {
    public static func ticks(seconds: Double) -> Int64 {
        guard seconds.isFinite, seconds > 0 else { return 0 }
        return Int64(min(seconds * 10_000_000, Double(Int64.max - 1024)))
    }
}

public struct UserPolicy: Codable, Sendable { public let EnableContentDownloading: Bool? }
