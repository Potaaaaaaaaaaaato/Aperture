import Foundation

public struct MediaSegment: Identifiable, Equatable, Sendable {
    public enum Kind: String, Sendable {
        case recap = "Recap", intro = "Intro", outro = "Outro"
        public var label: String {
            switch self {
            case .recap: return "Passer le récapitulatif"
            case .intro: return "Passer l’introduction"
            case .outro: return "Passer le générique de fin"
            }
        }
        fileprivate var priority: Int {
            switch self { case .recap: return 0; case .intro: return 1; case .outro: return 2 }
        }
    }
    public let kind: Kind
    public let start: Double
    public let end: Double
    public var id: String { "\(kind.rawValue):\(start):\(end)" }

    public init?(kind: Kind, start: Double, end: Double) {
        guard start.isFinite, end.isFinite, start >= 0, end > start else { return nil }
        self.kind = kind; self.start = start; self.end = end
    }

    /// Bounds are checked against the actual loaded file, not just server metadata.
    public static func active(in segments: [MediaSegment], at position: Double, duration: Double) -> MediaSegment? {
        guard position.isFinite, duration.isFinite, duration > 0 else { return nil }
        return segments.filter { $0.start <= position && position < $0.end && $0.end <= duration }
            .min {
                if $0.kind.priority != $1.kind.priority { return $0.kind.priority < $1.kind.priority }
                if $0.end != $1.end { return $0.end < $1.end }
                return $0.start < $1.start
            }
    }
}

struct MediaSegmentPage: Decodable {
    struct Entry: Decodable {
        let `Type`: String?
        let StartTicks: Int64?
        let EndTicks: Int64?
        var segment: MediaSegment? {
            guard let type = Type, let kind = MediaSegment.Kind(rawValue: type),
                  let start = StartTicks, let end = EndTicks else { return nil }
            return MediaSegment(kind: kind, start: Double(start) / 10_000_000, end: Double(end) / 10_000_000)
        }
    }
    let Items: [Entry]?
}

struct LegacyMediaSegments: Decodable {
    struct Entry: Decodable {
        let Start: Double?
        let End: Double?
        let Valid: Bool?
        func segment(_ kind: MediaSegment.Kind) -> MediaSegment? {
            guard Valid == true, let start = Start, let end = End else { return nil }
            return MediaSegment(kind: kind, start: start, end: end)
        }
    }
    let Recap: Entry?
    let Introduction: Entry?
    let Credits: Entry?
    var segments: [MediaSegment] {
        [Recap?.segment(.recap), Introduction?.segment(.intro), Credits?.segment(.outro)].compactMap { $0 }
    }
}
