import Foundation
import ApertureCore
import os

/// A bounded diagnostic surface: no per-frame files, exported URLs or secrets.
final class Logger: @unchecked Sendable {
    static let shared = Logger()
    private let output = os.Logger(subsystem: "local.aperture.tv", category: "playback")
    private init() {}
    func log(_ message: String, type: String = "General") {
        let safe = DiagnosticRedactor.redact(message)
        switch type {
        case "Error": output.error("\(safe, privacy: .public)")
        case "Warn": output.warning("\(safe, privacy: .public)")
        default: output.debug("\(safe, privacy: .public)")
        }
    }
}
