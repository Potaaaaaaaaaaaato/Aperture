import Foundation

/// Identifiers belong to mpv, never to the position of a track in a menu.
public struct PlaybackTrack: Identifiable, Equatable, Sendable {
    public let ffIndex: Int?
    public let id: Int
    public let title: String?
    public let language: String?
    public let codec: String?
    public let channels: Int?
    public let selected: Bool
    public let externalFilename: String?

    public init?(properties: [String: Any]) {
        guard let id = properties["id"] as? Int, id > 0 else { return nil }
        self.id = id
        ffIndex = properties["ffIndex"] as? Int
        title = properties["title"] as? String
        language = properties["lang"] as? String
        codec = properties["codec"] as? String
        channels = properties["channels"] as? Int
        selected = properties["selected"] as? Bool ?? false
        externalFilename = properties["externalFilename"] as? String
    }

    public var label: String {
        let name = Self.languageName(language)
        let cleanTitle = title?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let cleanTitle, !cleanTitle.isEmpty {
            if let name, cleanTitle.localizedCaseInsensitiveCompare(name) != .orderedSame {
                return "\(name) — \(cleanTitle)"
            }
            return cleanTitle
        }
        return name ?? "Piste \(id)"
    }

    public var detail: String {
        [codec?.uppercased(), channels.flatMap { $0 == 1 ? "Mono" : ($0 > 1 ? "\($0) canaux" : nil) }]
            .compactMap { $0 }.joined(separator: " · ")
    }

    public static func languageName(_ code: String?) -> String? {
        guard let code, !code.isEmpty, !["und", "unknown"].contains(code.lowercased()) else { return nil }
        return Locale(identifier: "fr").localizedString(forLanguageCode: code)?.localizedCapitalized ?? code.uppercased()
    }
}
