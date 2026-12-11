import Foundation

enum JellyfinAuthorization {
    private static let unreserved = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")

    private static var deviceName: String {
        #if os(iOS)
        return "iOS"
        #else
        return "Apple TV"
        #endif
    }

    static func header(deviceID: String, token: String? = nil) -> String {
        var fields = [("Client", "Aperture"), ("Device", deviceName), ("DeviceId", deviceID), ("Version", Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.1.1")]
        if let token { fields.append(("Token", token)) }
        return "MediaBrowser " + fields.map { "\($0.0)=\"\(encode($0.1))\"" }.joined(separator: ", ")
    }

    /// mpv's string-list property splits on commas. The token-only scheme is
    /// supported by Jellyfin, which resolves device metadata from the session.
    static func mediaHeader(token: String) -> String { "MediaBrowser Token=\"\(encode(token))\"" }

    private static func encode(_ value: String) -> String {
        value.addingPercentEncoding(withAllowedCharacters: unreserved)
            ?? value.utf8.map { String(format: "%%%02X", $0) }.joined()
    }
}
