import ApertureCore
import SwiftUI
import AVFoundation

struct PlayerScreen: View {
    enum TrackPicker: String, Identifiable { case audio, subtitles; var id: String { rawValue } }
    @State private var currentRequest: PlaybackRequest
    let client: JellyfinClient?

    let onPlaybackClosed: (@MainActor (Task<Void, Never>) -> Void)?

    init(request: PlaybackRequest, client: JellyfinClient? = nil,
         onPlaybackClosed: (@MainActor (Task<Void, Never>) -> Void)? = nil) {
        self.onPlaybackClosed = onPlaybackClosed
        _currentRequest = State(initialValue: request)
        self.client = client
    }

    var body: some View {
        PlayerSessionScreen(request: currentRequest, client: client, onPlaybackClosed: onPlaybackClosed) { episode in
            currentRequest = episode
        }
        .id(currentRequest.id)
        .preferredColorScheme(.dark)
        .tint(.white)
    }
}

private struct PlayerSessionScreen: View {
    private enum Control: Hashable { case surface, close, backward, play, forward, audio, subtitles, scaling, skip, timeline, previous, next }
    let request: PlaybackRequest
    var client: JellyfinClient?
    let onPlaybackClosed: (@MainActor (Task<Void, Never>) -> Void)?
    let onEpisode: (PlaybackRequest) -> Void
    @EnvironmentObject private var app: AppModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var model = PlaybackModel()
    @State private var controlsVisible = true
    @State private var hideTask: Task<Void, Never>?
    @FocusState private var focused: Control?
    @State private var lastControl: Control = .play
    @State private var trackPicker: PlayerScreen.TrackPicker?
    @State private var switchingEpisode = false
    @State private var episodeTask: Task<Void, Never>?

    var body: some View {
        ZStack {
            Color.black
            VideoSurface(layer: model.engine.displayLayer)
            if !controlsVisible {
                Color.clear.focusable().focusEffectDisabled().focused($focused, equals: .surface)
            }
            if model.loading { ProgressView().scaleEffect(1.3) }
            if let error = model.error {
                StatusView(title: "Lecture indisponible", message: error, actionTitle: "Fermer", action: finish)
            } else if controlsVisible {
                VStack(alignment: .leading) {
                    HStack {
                        Text(model.title).font(.title2.bold()); Spacer()
                        Button("Fermer", systemImage: "xmark", action: finish).focused($focused, equals: .close)
                    }
                    if app.preferences.showDiagnostics, !model.diagnosticLines.isEmpty {
                        Text(model.diagnosticLines.joined(separator: "\n"))
                            .font(.callout.monospaced())
                            .foregroundStyle(.white)
                            .padding(16)
                            .background(.black.opacity(0.7), in: RoundedRectangle(cornerRadius: 12))
                            .allowsHitTesting(false)
                    }
                    Spacer()
                    VStack(spacing: 24) {
                        PlaybackTimeline(position: model.position, duration: model.duration, highlighted: focused == .timeline)
                            .focusable(model.duration > 0)
                            .focusEffectDisabled()
                            .focused($focused, equals: .timeline)
                            .onMoveCommand { direction in
                                reveal()
                                switch direction {
                                case .left: model.seek(-15)
                                case .right: model.seek(15)
                                // Down is resolved by the transport region's native default focus.
                                // Redirecting here happens after tvOS briefly focuses its geometric candidate.
                                case .down: break
                                case .up: focused = model.activeSegment == nil ? .close : .skip
                                default: break
                                }
                            }
                            .accessibilityLabel("Barre de lecture")
                            .accessibilityValue("\(time(model.position)) sur \(time(model.duration))")
                            .accessibilityHint("Gauche ou droite pour reculer ou avancer de 15 secondes")
                            .accessibilityAdjustableAction { direction in
                                switch direction {
                                case .increment: model.seek(15)
                                case .decrement: model.seek(-15)
                                @unknown default: break
                                }
                                reveal()
                            }
                        HStack { Text(time(model.position)); Spacer(); Text(time(model.duration)) }.font(.callout.monospacedDigit())
                        transportControls
                    }
                }
                .padding(65)
                .background(LinearGradient(colors: [.black.opacity(0.65), .clear, .black.opacity(0.8)], startPoint: .top, endPoint: .bottom))
            }
            if let segment = model.activeSegment, !model.loading, model.error == nil, trackPicker == nil {
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        Button(segment.kind.label, systemImage: "forward.end.fill") { model.skipSegment() }
                            .focused($focused, equals: .skip)
                    }
                    .focusSection()
                }
                .padding(.horizontal, 65)
                .padding(.bottom, controlsVisible ? 250 : 65)
            }
        }
        .ignoresSafeArea()
        .sheet(item: $trackPicker, onDismiss: { reveal() }) { kind in
            PlaybackTrackPicker(model: model, kind: kind)
        }
        .onPlayPauseCommand { model.toggle(); reveal() }
        .onMoveCommand { _ in reveal() }
        .onExitCommand(perform: finish)
        .task { await model.open(request, client: client, preferences: app.preferences, onPlaybackClosed: onPlaybackClosed); reveal() }
        .onChange(of: controlsVisible) { _, visible in
            if visible { model.refreshDiagnostics() }
        }
        .onChange(of: model.paused) { _, paused in if paused { reveal() } }
        .onChange(of: model.ended) { _, ended in
            if ended {
                if app.preferences.autoplayNextEpisode, request.item?.Type == "Episode", let next = model.nextEpisode {
                    switchEpisode(next, automatic: true)
                } else { finish() }
            }
        }
        .onChange(of: model.activeSegment?.id) { _, id in
            if id == nil {
                if lastControl == .skip { lastControl = .play }
                if focused == .skip { focused = controlsVisible ? .play : .surface }
            } else if !controlsVisible && trackPicker == nil {
                focused = .skip
            }
        }
        .onChange(of: focused) { previous, control in
            if let control, control != .surface { lastControl = control }
            if controlsVisible && (control == .timeline || previous == .timeline) { reveal() }
        }
        .onChange(of: scenePhase) { _, phase in if phase != .active { model.engine.pause() } }
        .onDisappear { hideTask?.cancel(); episodeTask?.cancel(); model.close() }
    }

    private func reveal() {
        let restoreFocus = !controlsVisible || focused == nil || focused == .surface
        controlsVisible = true
        hideTask?.cancel()
        hideTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(5))
            guard !Task.isCancelled, !model.paused, model.error == nil, trackPicker == nil else { return }
            controlsVisible = false
            focused = model.activeSegment == nil ? .surface : .skip
        }
        if restoreFocus { focused = lastControl }
    }
    private var transportControls: some View {
        ZStack {
            HStack {
                if request.item?.Type == "Episode" {
                    HStack(spacing: 25) {
                        Button("Épisode précédent", systemImage: "backward.end.fill") { switchEpisode(model.previousEpisode) }
                            .labelStyle(.iconOnly).focused($focused, equals: .previous)
                            .disabled(model.previousEpisode == nil || switchingEpisode)
                        Button("Épisode suivant", systemImage: "forward.end.fill") { switchEpisode(model.nextEpisode) }
                            .labelStyle(.iconOnly).focused($focused, equals: .next)
                            .disabled(model.nextEpisode == nil || switchingEpisode)
                    }
                    .focusSection()
                }
                Spacer()
                HStack(spacing: 25) {
                    Button(model.zoomedToFill ? "Ajuster" : "Remplir l’écran",
                           systemImage: model.zoomedToFill ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right") {
                        model.setManualZoom(!model.zoomedToFill)
                        reveal()
                    }
                    .labelStyle(.iconOnly).focused($focused, equals: .scaling)
                    .overlay(alignment: .top) {
                        if focused == .scaling {
                            Text(model.zoomedToFill ? "Ajuster" : "Remplir l’écran")
                                .font(.caption)
                                .foregroundStyle(.white)
                                .fixedSize()
                                .offset(y: -38)
                                .allowsHitTesting(false)
                        }
                    }
                    Button("Langue audio", systemImage: "speaker.wave.2") { showTracks(.audio) }
                        .labelStyle(.iconOnly).focused($focused, equals: .audio)
                    Button("Sous-titres", systemImage: "captions.bubble") { showTracks(.subtitles) }
                        .labelStyle(.iconOnly).focused($focused, equals: .subtitles)
                }
                .focusSection()
            }
            HStack(spacing: 35) {
                Button("−15 s", systemImage: "gobackward.15") { model.seek(-15); reveal() }
                    .focused($focused, equals: .backward)
                Button(model.paused ? "Lecture" : "Pause", systemImage: model.paused ? "play.fill" : "pause.fill") { model.toggle(); reveal() }
                    .focused($focused, equals: .play)
                Button("+15 s", systemImage: "goforward.15") { model.seek(15); reveal() }
                    .focused($focused, equals: .forward)
            }
            .focusSection()
        }
        .defaultFocus($focused, .play, priority: focused == .timeline ? .userInitiated : .automatic)
    }

    private func switchEpisode(_ episode: MediaItem?, automatic: Bool = false) {
        guard let episode, !switchingEpisode else { return }
        switchingEpisode = true
        hideTask?.cancel()
        // Stop/report/tear down the old session before constructing a new engine and its UI.
        model.loading = true
        model.close()
        episodeTask = Task { @MainActor in
            await model.waitUntilReported()
            guard !Task.isCancelled else { return }
            onEpisode(.jellyfin(episode, start: automatic ? 0 : episode.resumeSeconds))
        }
    }

    private func showTracks(_ kind: PlayerScreen.TrackPicker) {
        hideTask?.cancel()
        model.refreshTracks()
        trackPicker = kind
    }
    private func finish() { episodeTask?.cancel(); model.close(); dismiss() }
    private func time(_ seconds: Double) -> String {
        let total = Int(max(0, seconds.isFinite ? seconds : 0))
        return total >= 3600 ? String(format: "%d:%02d:%02d", total / 3600, total / 60 % 60, total % 60) : String(format: "%d:%02d", total / 60, total % 60)
    }
}

private struct VideoSurface: UIViewRepresentable {
    let layer: AVSampleBufferDisplayLayer
    func makeUIView(context: Context) -> SurfaceView { SurfaceView(videoLayer: layer) }
    func updateUIView(_ uiView: SurfaceView, context: Context) { }

    final class SurfaceView: UIView {
        let videoLayer: AVSampleBufferDisplayLayer
        init(videoLayer: AVSampleBufferDisplayLayer) {
            self.videoLayer = videoLayer
            super.init(frame: .zero)
            backgroundColor = .black
            layer.addSublayer(videoLayer)
        }
        required init?(coder: NSCoder) { fatalError("Not supported") }
        override func layoutSubviews() {
            super.layoutSubviews()
            CATransaction.begin(); CATransaction.setDisableActions(true)
            videoLayer.frame = bounds
            CATransaction.commit()
        }
    }
}
