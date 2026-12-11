import ApertureCore
import Foundation
import Security

enum SessionVault {
    private static let service = "Aperture.Local.Jellyfin"
    private static var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: service, kSecAttrAccount as String: "session"]
    }

    static func load() throws -> JellyfinSession? {
        var attributes = query
        attributes[kSecReturnData as String] = true
        attributes[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        let status = SecItemCopyMatching(attributes as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = result as? Data else { throw VaultError.failed }
        return try JSONDecoder().decode(JellyfinSession.self, from: data)
    }

    static func save(_ session: JellyfinSession) throws {
        let data = try JSONEncoder().encode(session)
        let status = SecItemUpdate(query as CFDictionary, [kSecValueData as String: data] as CFDictionary)
        if status == errSecItemNotFound {
            var attributes = query
            attributes[kSecValueData as String] = data
            attributes[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
            guard SecItemAdd(attributes as CFDictionary, nil) == errSecSuccess else { throw VaultError.failed }
        } else if status != errSecSuccess { throw VaultError.failed }
    }

    static func remove() throws {
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else { throw VaultError.failed }
    }

    enum VaultError: LocalizedError {
        case failed
        var errorDescription: String? { "Impossible d’accéder à la connexion enregistrée dans le trousseau." }
    }
}
