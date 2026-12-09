import Foundation

public enum DiagnosticRedactor {
    public static func redact(_ message: String) -> String {
        var result = message.replacingOccurrences(of: #"(?i)\b(?:https?|file)://[^\s<>\"']+"#, with: "[adresse masquée]", options: .regularExpression)
        result = result.replacingOccurrences(of: #"(?i)(?:api[_-]?key|access[_-]?token|x-emby-token|authorization|cookie)\s*[:=]\s*[^\r\n]+"#, with: "[authentification masquée]", options: .regularExpression)
        return result
    }
}
