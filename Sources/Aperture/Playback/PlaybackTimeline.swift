import ApertureCore
import SwiftUI

/// A lightweight directional control; no preview decoding or extra playback clock.
struct PlaybackTimeline: View {
    let position: Double
    let duration: Double
    let highlighted: Bool

    private var fraction: Double {
        guard duration.isFinite, duration > 0, position.isFinite else { return 0 }
        return min(1, max(0, position / duration))
    }

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let thickness: CGFloat = highlighted ? 8 : 4
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(highlighted ? 0.4 : 0.25))
                Capsule().fill(.white).frame(width: width * fraction)
                if highlighted {
                    Circle().fill(.white).frame(width: 20, height: 20)
                        .offset(x: max(0, min(width - 20, width * fraction - 10)))
                }
            }
            .frame(height: thickness)
            .frame(height: geometry.size.height)
        }
        .frame(height: 30)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
    }
}
