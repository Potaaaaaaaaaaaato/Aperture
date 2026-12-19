import Foundation

public enum ApertureError: Error, LocalizedError, Equatable {
    case invalidServer, invalidResponse, unauthorized, signInRejected, http(Int), incompatibleMedia, unsafeURL

    case signInForbidden(String)

    public var errorDescription: String? {
        switch self {
        case .invalidServer: return "Saisissez une adresse de serveur HTTP ou HTTPS valide."
        case .invalidResponse: return "La réponse du serveur est incomplète ou illisible."
        case .unauthorized: return "Le serveur refuse l’accès à cette session. Reconnectez-vous si le problème persiste."
        case .signInRejected: return "Le serveur n’a pas accepté la connexion. Vérifiez le compte et l’adresse du serveur."
        case .signInForbidden(let reason): return "Connexion refusée (403). Motif du serveur : \(reason)"
        case .http(let code): return "Le serveur a répondu avec une erreur (\(code))."
        case .incompatibleMedia: return "Aucun flux compatible n’est disponible. Le serveur doit autoriser le transcodage pour ce média."
        case .unsafeURL: return "Le serveur a proposé une adresse de lecture extérieure à cette connexion."
        }
    }
}

public struct ServerAddress: Codable, Hashable, Sendable {
    public let url: URL

    public init(_ value: String) throws {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard var parts = URLComponents(string: trimmed),
              ["http", "https"].contains(parts.scheme?.lowercased() ?? ""),
              let host = parts.host, !host.isEmpty,
              parts.user == nil, parts.password == nil, parts.query == nil, parts.fragment == nil,
              parts.port.map({ (1...65535).contains($0) }) ?? true else { throw ApertureError.invalidServer }
        parts.scheme = parts.scheme?.lowercased()
        parts.host = host.lowercased()
        while parts.path.hasSuffix("/") { parts.path.removeLast() }
        guard let url = parts.url else { throw ApertureError.invalidServer }
        self.url = url
    }

    public func endpoint(_ path: String, query: [URLQueryItem] = []) throws -> URL {
        var result = url
        for component in path.split(separator: "/") { result.appendPathComponent(String(component)) }
        guard var parts = URLComponents(url: result, resolvingAgainstBaseURL: false) else { throw ApertureError.invalidServer }
        if !query.isEmpty { parts.queryItems = query }
        guard let url = parts.url else { throw ApertureError.invalidServer }
        return url
    }

    public func contains(_ candidate: URL) -> Bool {
        guard let a = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let b = URLComponents(url: candidate, resolvingAgainstBaseURL: false),
              a.scheme?.lowercased() == b.scheme?.lowercased(),
              a.host?.lowercased() == b.host?.lowercased(),
              (a.port ?? (a.scheme == "https" ? 443 : 80)) == (b.port ?? (b.scheme == "https" ? 443 : 80)),
              b.user == nil, b.password == nil else { return false }
        let base = url.standardized.path
        let path = candidate.standardized.path
        return base.isEmpty || base == "/" || path == base || path.hasPrefix(base + "/")
    }

    public func streamURL(_ supplied: String) throws -> URL {
        // Jellyfin returns an origin-relative URL, including its configured base path.
        guard let result = URL(string: supplied, relativeTo: url.appendingPathComponent("/"))?.absoluteURL,
              contains(result) else { throw ApertureError.unsafeURL }
        return result
    }
}
