import Foundation

/// Small static snapshot. Never includes URLs, headers, paths or arbitrary metadata.
public enum PlaybackDiagnostic {
    public static func lines(method: String?, quality: PlaybackPreferences.Quality, info: [String: Any]) -> [String] {
        let methodLabel: String
        switch method {
        case "DirectPlay": methodLabel = "Lecture directe"
        case "DirectStream": methodLabel = "Remuxage"
        case "Transcode": methodLabel = "Transcodage"
        default: methodLabel = "Vidéo embarquée"
        }
        var lines = [methodLabel + (method == nil ? "" : " · Plafond configuré : \(quality.label)")]
        var video: [String] = []
        if let codec = identifier(info["videoCodec"]) { video.append(codec.uppercased()) }
        if let width = info["videoWidth"] as? Int, let height = info["videoHeight"] as? Int,
           (1...32768).contains(width), (1...32768).contains(height) { video.append("\(width) × \(height)") }
        if let fps = info["fps"] as? Double, fps.isFinite, fps > 0, fps <= 240 {
            video.append(String(format: "%.2f images/s", fps))
        }
        if !video.isEmpty { lines.append("Vidéo : " + video.joined(separator: " · ")) }
        if let codec = identifier(info["audioCodec"]) { lines.append("Audio : " + codec.uppercased()) }
        if let decoder = info["hwdec"] as? String {
            switch decoder {
            case "videotoolbox", "videotoolbox-copy": lines.append("Décodage : VideoToolbox")
            case "no", "none", "": lines.append("Décodage : logiciel")
            default: break
            }
        }
        return lines
    }

    private static func identifier(_ value: Any?) -> String? {
        guard let value = value as? String, !value.isEmpty, value.count <= 32,
              value.unicodeScalars.allSatisfy({ CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-.+").contains($0) }) else { return nil }
        return value
    }
}
