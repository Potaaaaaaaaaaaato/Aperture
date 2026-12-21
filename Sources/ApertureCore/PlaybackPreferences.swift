import Foundation

/// Local overrides, scoped to one server/account. Credentials never enter this store.
public struct PlaybackPreferences: Codable, Equatable, Sendable {
    public var audioLanguage = ""
    public var subtitleLanguage = ""
    public var subtitleMode = SubtitleMode.server
    public var subtitleSize = SubtitleSize.normal
    public var autoplayNextEpisode = false
    public var autoZoomFourByThree = true
    public var recapSkip = SkipMode.button
    public var introSkip = SkipMode.button
    public var outroSkip = SkipMode.button
    public var quality = Quality.standard
    public var showDiagnostics = false
    public init() {}

    // New settings must not discard language/episode choices saved by earlier builds.
    private enum CodingKeys: String, CodingKey {
        case audioLanguage, subtitleLanguage, subtitleMode, subtitleSize, autoplayNextEpisode
        case autoZoomFourByThree
        case recapSkip, introSkip, outroSkip, quality, showDiagnostics
    }
    public init(from decoder: Decoder) throws {
        self.init()
        let values = try decoder.container(keyedBy: CodingKeys.self)
        audioLanguage = try values.decodeIfPresent(String.self, forKey: .audioLanguage) ?? audioLanguage
        subtitleLanguage = try values.decodeIfPresent(String.self, forKey: .subtitleLanguage) ?? subtitleLanguage
        subtitleMode = try values.decodeIfPresent(SubtitleMode.self, forKey: .subtitleMode) ?? subtitleMode
        subtitleSize = try values.decodeIfPresent(SubtitleSize.self, forKey: .subtitleSize) ?? subtitleSize
        autoplayNextEpisode = try values.decodeIfPresent(Bool.self, forKey: .autoplayNextEpisode) ?? autoplayNextEpisode
        autoZoomFourByThree = try values.decodeIfPresent(Bool.self, forKey: .autoZoomFourByThree) ?? autoZoomFourByThree
        recapSkip = try values.decodeIfPresent(SkipMode.self, forKey: .recapSkip) ?? recapSkip
        introSkip = try values.decodeIfPresent(SkipMode.self, forKey: .introSkip) ?? introSkip
        outroSkip = try values.decodeIfPresent(SkipMode.self, forKey: .outroSkip) ?? outroSkip
        quality = try values.decodeIfPresent(Quality.self, forKey: .quality) ?? quality
        showDiagnostics = try values.decodeIfPresent(Bool.self, forKey: .showDiagnostics) ?? showDiagnostics
    }

    /// Use display aspect ratio, including anamorphic pixel aspect metadata.
    public static func isFourByThree(displayAspect: Double) -> Bool {
        displayAspect.isFinite && abs(displayAspect - 4.0 / 3.0) < 0.02
    }

    public enum SkipMode: String, Codable, CaseIterable, Sendable {
        case button, automatic, hidden
        public var label: String {
            switch self {
            case .button: return "Afficher le bouton"
            case .automatic: return "Passer automatiquement"
            case .hidden: return "Ne rien proposer"
            }
        }
    }

    public enum Quality: String, Codable, CaseIterable, Sendable {
        case economical, balanced, high, standard
        public var megabits: Int {
            switch self { case .economical: return 4; case .balanced: return 8; case .high: return 12; case .standard: return 20 }
        }
        public var bitrate: Int { megabits * 1_000_000 }
        public var label: String { "\(megabits) Mbit/s" }
    }

    public func skipMode(for kind: MediaSegment.Kind) -> SkipMode {
        switch kind { case .recap: return recapSkip; case .intro: return introSkip; case .outro: return outroSkip }
    }


    public enum SubtitleMode: String, Codable, CaseIterable, Sendable {
        case server, off, forced, on
        public var label: String {
            switch self {
            case .server: return "Selon le compte Jellyfin"
            case .off: return "Désactivés"
            case .forced: return "Forcés uniquement"
            case .on: return "Activés"
            }
        }
    }
    public enum SubtitleSize: String, Codable, CaseIterable, Sendable {
        case small, normal, large
        public var label: String { switch self { case .small: return "Petite"; case .normal: return "Normale"; case .large: return "Grande" } }
        public var scale: Double { switch self { case .small: return 0.8; case .normal: return 1; case .large: return 1.3 } }
    }

    public static func language(_ code: String?) -> String {
        let code = (code ?? "").lowercased().split(separator: "-").first.map(String.init) ?? ""
        return ["fra": "fr", "fre": "fr", "eng": "en", "deu": "de", "ger": "de", "spa": "es", "ita": "it", "jpn": "ja", "por": "pt" ][code] ?? code
    }

    public func audioIndex(in source: MediaSource) -> Int? {
        guard !audioLanguage.isEmpty else { return source.DefaultAudioStreamIndex }
        return source.MediaStreams?.first { $0.Type == "Audio" && Self.language($0.Language) == Self.language(audioLanguage) }?.Index ?? source.DefaultAudioStreamIndex
    }

    public func subtitleIndex(in source: MediaSource) -> Int? {
        if subtitleMode == .off { return -1 }
        if subtitleMode == .server { return source.DefaultSubtitleStreamIndex ?? -1 }
        let streams = source.MediaStreams ?? []
        let inherited = streams.first { $0.Type == "Subtitle" && $0.Index == source.DefaultSubtitleStreamIndex }?.Language
        let audio = streams.first { $0.Type == "Audio" && $0.Index == audioIndex(in: source) }?.Language
        let target = Self.language(subtitleLanguage.isEmpty ? (inherited ?? audio) : subtitleLanguage)
        // Never select an arbitrary language, or an unsupported external bitmap track.
        guard !target.isEmpty else { return -1 }
        let candidates = streams.filter {
            $0.Type == "Subtitle" && Self.language($0.Language) == target &&
            ($0.IsExternal != true || ["srt", "subrip", "ass", "ssa", "vtt", "webvtt"].contains($0.Codec?.lowercased() ?? ""))
        }
        if subtitleMode == .forced { return candidates.first { $0.IsForced == true }?.Index ?? -1 }
        return candidates.first { $0.IsForced != true }?.Index ?? candidates.first?.Index ?? -1
    }
}

public enum PlaybackPreferenceStore {
    public static func key(server: ServerAddress, userID: String) -> String {
        let identity = server.url.absoluteString + "\n" + userID
        return "playback.preferences.v1." + Data(identity.utf8).base64EncodedString()
    }
    public static func load(server: ServerAddress, userID: String, defaults: UserDefaults = .standard) -> PlaybackPreferences {
        guard let data = defaults.data(forKey: key(server: server, userID: userID)),
              let value = try? JSONDecoder().decode(PlaybackPreferences.self, from: data) else { return PlaybackPreferences() }
        return value
    }
    public static func save(_ value: PlaybackPreferences, server: ServerAddress, userID: String, defaults: UserDefaults = .standard) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        defaults.set(data, forKey: key(server: server, userID: userID))
    }
}
