import Foundation

/// One instance per media. Backwards seeking never re-arms an automatic skip.
public struct SegmentSkipPolicy {
    private var consumed: Set<String> = []
    public init() {}

    public struct Decision: Equatable {
        public let button: MediaSegment?
        public let automatic: MediaSegment?
    }

    public mutating func evaluate(segments: [MediaSegment], position: Double, duration: Double,
                                  preferences: PlaybackPreferences, canSkipAutomatically: Bool) -> Decision {
        let eligible = segments.filter { preferences.skipMode(for: $0.kind) != .hidden }
        guard let segment = MediaSegment.active(in: eligible, at: position, duration: duration) else {
            return Decision(button: nil, automatic: nil)
        }
        switch preferences.skipMode(for: segment.kind) {
        case .button: return Decision(button: segment, automatic: nil)
        case .automatic:
            guard canSkipAutomatically, consumed.insert(segment.id).inserted else {
                return Decision(button: nil, automatic: nil)
            }
            return Decision(button: nil, automatic: segment)
        case .hidden: return Decision(button: nil, automatic: nil)
        }
    }
}
