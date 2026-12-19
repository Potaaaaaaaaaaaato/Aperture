import SwiftUI
import AVFoundation
import ApertureCore

struct MobilePlayer: View {
    @State private var current: PlaybackRequest
    let client: JellyfinClient?
    let onPlaybackClosed: (@MainActor (Task<Void, Never>) -> Void)?
    init(request: PlaybackRequest, client: JellyfinClient? = nil,
         onPlaybackClosed: (@MainActor (Task<Void, Never>) -> Void)? = nil) {
        _current = State(initialValue: request)
        self.client = client
        self.onPlaybackClosed = onPlaybackClosed
    }
    var body: some View {
        MobilePlayerSession(request: current, client: client, onPlaybackClosed: onPlaybackClosed) { current = $0 }
            .id(current.id)
            .preferredColorScheme(.dark)
            .tint(.white)
    }
}

private struct MobilePlayerSession: View {
    let request: PlaybackRequest
    var client: JellyfinClient?
    var onPlaybackClosed: (@MainActor (Task<Void, Never>) -> Void)?
    let onEpisode: (PlaybackRequest) -> Void
    @State private var episodeTask: Task<Void, Never>?
    @State private var switching = false
    @EnvironmentObject private var app: AppModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var model = PlaybackModel()
    @State private var controls = true
    @State private var hideTask: Task<Void, Never>?
    @State private var backgroundTask: Task<Void, Never>?
    @State private var seekDestination: Double?
    @State private var lastSeek = Date.distantPast
    @State private var seekFeedback: Int?
    @State private var feedbackTask: Task<Void, Never>?
    @State private var scrubbing = false
    @State private var target: Double = 0
    @State private var tracks: TrackKind?
    enum TrackKind: String, Identifiable { case audio, subtitles; var id: String { rawValue } }

    var body: some View {
        GeometryReader { geometry in
            let landscape = geometry.size.width > geometry.size.height
            // Keep transport on the image on iPad and in narrow landscape windows.
            let bottomTransport = landscape && UIDevice.current.userInterfaceIdiom != .pad && geometry.size.width >= 700
            ZStack {
                Color.black.ignoresSafeArea()
                MobileVideoSurface(layer: model.engine.displayLayer)
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .gesture(videoTapGesture(width: geometry.size.width))
                if (controls || model.error != nil) && !model.pictureInPictureActive {
                    VStack(spacing: 20) {
                        HStack {
                            Button("Fermer", systemImage: "xmark") { model.close(); dismiss() }
                                .labelStyle(.iconOnly).buttonStyle(.glass).buttonBorderShape(.capsule).controlSize(.large)
                            Text(model.title).font(.headline).lineLimit(2)
                            Spacer()
                            if model.engine.isPictureInPictureSupported() {
                                iconButton("Image dans l’image", icon: "pip.enter") {
                                    model.engine.startPictureInPicture()
                                }
                                .disabled(!model.pictureInPicturePossible || model.loading)
                            }
                        }
                        if app.preferences.showDiagnostics, !model.diagnosticLines.isEmpty {
                            Text(model.diagnosticLines.joined(separator: "\n"))
                                .font(.caption.monospaced())
                                .foregroundStyle(.white)
                                .padding(12)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(.black.opacity(0.7), in: RoundedRectangle(cornerRadius: 12))
                                .allowsHitTesting(false)
                        }
                        Spacer()
                        if let error = model.error { Text(error).multilineTextAlignment(.center) }
                        if let error = model.trackError {
                            Text(error).font(.callout).multilineTextAlignment(.center)
                        }
                        Spacer()
                        if let segment = model.activeSegment {
                            Button(segment.kind.label) { model.skipSegment(); reveal() }.buttonStyle(.glass)
                        }
                        VStack(spacing: 6) {
                            Slider(value: Binding(get: { scrubbing ? target : min(model.position, max(1, model.duration)) },
                                                  set: {
                                                      target = $0
                                                      // Accessibility changes can bypass the drag lifecycle.
                                                      if !scrubbing, model.duration > 0, !model.loading {
                                                          model.engine.seekTo(position: target, exact: true)
                                                          reveal()
                                                      }
                                                  }),
                                   in: 0...max(1, model.duration), onEditingChanged: { editing in
                                if editing { target = model.position }
                                scrubbing = editing
                                hideTask?.cancel()
                                if !editing {
                                    model.engine.seekTo(position: target, exact: true)
                                    reveal()
                                }
                            })
                            .disabled(model.duration <= 0 || model.loading)
                            .accessibilityLabel("Progression")
                            HStack {
                                Text(time(scrubbing ? target : model.position)); Spacer(); Text(time(model.duration))
                            }.font(.caption.monospacedDigit())
                            if bottomTransport {
                                landscapeControls
                            } else {
                                GlassEffectContainer(spacing: 12) { sideControls }
                                    .padding(.top, 8)
                            }
                        }
                    }
                    .padding(UIDevice.current.userInterfaceIdiom == .pad ? 28 : 20)
                    .frame(maxWidth: UIDevice.current.userInterfaceIdiom == .pad ? 1100 : .infinity)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .transition(.opacity)
                    .background {
                        GeometryReader { background in
                            Color.clear
                                .contentShape(Rectangle())
                                .gesture(videoTapGesture(width: background.size.width))
                        }
                    }
                    if !bottomTransport {
                        GlassEffectContainer(spacing: 12) { transportControls }
                            .transition(.opacity)
                    }
                }
                if let offset = seekFeedback, !model.pictureInPictureActive {
                    HStack {
                        if offset > 0 { Spacer() }
                        VStack(spacing: 6) {
                            Image(systemName: offset < 0 ? "backward.fill" : "forward.fill")
                                .font(.system(size: 28, weight: .medium))
                            Text(offset < 0 ? "−\(abs(offset)) s" : "+\(offset) s")
                                .font(.caption.weight(.semibold).monospacedDigit())
                        }
                        .foregroundStyle(.white)
                        .frame(width: 92, height: 92)
                        .background(.black.opacity(0.35), in: Circle())
                        .frame(width: geometry.size.width * 0.5)
                        if offset < 0 { Spacer() }
                    }
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                    .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.94)))
                }
                if model.loading { ProgressView().allowsHitTesting(false) }
            }
        }
        .simultaneousGesture(
            MagnifyGesture()
                .onChanged { value in
                    // A small threshold prevents accidental zoom from resting two fingers.
                    if value.magnification > 1.08 {
                        model.engine.setZoomedToFill(true)
                    } else if value.magnification < 0.92 {
                        model.engine.setZoomedToFill(false)
                    }
                }
        )
        .onChange(of: tracks) { _, kind in
            if kind == nil { reveal() }
        }
        .task {
            model.engine.setPictureInPictureHostVisible(true)
            await model.open(request, client: client, preferences: app.preferences, onPlaybackClosed: onPlaybackClosed)
            if scenePhase == .background { pauseWithoutPictureInPicture() }
            reveal()
        }
        .onChange(of: model.ended) { _, ended in
            if ended {
                if app.preferences.autoplayNextEpisode, let next = model.nextEpisode { switchEpisode(next, automatic: true) }
                else { model.close(); dismiss() }
            }
        }
        .onChange(of: model.paused) { _, paused in if paused { reveal() } }
        .onChange(of: scenePhase) { _, phase in
            backgroundTask?.cancel()
            if phase == .background { pauseWithoutPictureInPicture() }
            else if phase == .active { reveal() }
        }
        .onChange(of: model.pictureInPictureActive) { _, active in
            if active { hideTask?.cancel(); setControlsVisible(false) }
            else { reveal() }
        }
        .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.routeChangeNotification)) { note in
            if (note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt) == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue {
                model.engine.pause()
            }
        }
        .onDisappear {
            hideTask?.cancel(); backgroundTask?.cancel(); episodeTask?.cancel(); feedbackTask?.cancel()
            model.engine.setPictureInPictureHostVisible(false)
            model.close()
        }
    }

    // Exclusive recognition prevents the double tap from toggling controls.
    // Attach to backgrounds only so buttons and the timeline stay independent.
    private func videoTapGesture(width: CGFloat) -> some Gesture {
        SpatialTapGesture(count: 2)
            .exclusively(before: SpatialTapGesture(count: 1))
            .onEnded { value in
                switch value {
                case .first(let tap):
                    guard model.error == nil, model.duration > 0,
                          !model.pictureInPictureActive, !scrubbing else { return }
                    // Keep the gesture's background alive throughout a burst.
                    if controls { reveal() }
                    let offset = tap.location.x < width / 2 ? -15 : 15
                    let now = Date()
                    let continuing = now.timeIntervalSince(lastSeek) < 0.9
                    let origin = continuing ? (seekDestination ?? model.position) : model.position
                    let destination = min(model.duration, max(0, origin + Double(offset)))
                    seekDestination = destination
                    lastSeek = now
                    model.engine.seekTo(position: destination, exact: true)
                    feedbackTask?.cancel()
                    withAnimation(reduceMotion ? nil : .easeOut(duration: 0.12)) {
                        if continuing, let previous = seekFeedback, (previous < 0) == (offset < 0) {
                            seekFeedback = previous + offset
                        } else {
                            seekFeedback = offset
                        }
                    }
                    feedbackTask = Task { @MainActor in
                        try? await Task.sleep(for: .milliseconds(900))
                        guard !Task.isCancelled else { return }
                        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.16)) {
                            seekFeedback = nil
                        }
                    }
                case .second:
                    toggleControls()
                }
            }
    }

    private var landscapeControls: some View {
        GlassEffectContainer(spacing: 12) {
            ZStack {
                sideControls
                transportControls
            }
        }
        .padding(.top, 8)
    }

    private var sideControls: some View {
        HStack {
            if request.item?.Type == "Episode" {
                HStack(spacing: 12) {
                    iconButton("Épisode précédent", icon: "backward.end.fill") { switchEpisode(model.previousEpisode) }
                        .disabled(model.previousEpisode == nil || switching)
                    iconButton("Épisode suivant", icon: "forward.end.fill") { switchEpisode(model.nextEpisode) }
                        .disabled(model.nextEpisode == nil || switching)
                }
            }
            Spacer(minLength: 12)
            HStack(spacing: 12) {
                trackButton(.audio)
                trackButton(.subtitles)
            }
        }
    }

    private var transportControls: some View {
        HStack(spacing: 12) {
            iconButton("Reculer de 15 secondes", icon: "gobackward.15") { model.seek(-15) }
            iconButton(model.paused ? "Lecture" : "Pause", icon: model.paused ? "play.fill" : "pause.fill") { model.toggle() }
            iconButton("Avancer de 15 secondes", icon: "goforward.15") { model.seek(15) }
        }
    }

    private func iconButton(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button { action(); reveal() } label: {
            Label(title, systemImage: icon)
                .labelStyle(.iconOnly)
                .font(.system(size: 18, weight: .medium))
                .frame(width: 24, height: 24)
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.capsule)
        .controlSize(.large)
        .accessibilityLabel(title)
    }

    private func trackButton(_ kind: TrackKind) -> some View {
        let title = kind == .audio ? "Langue audio" : "Sous-titres"
        return Button {
            hideTask?.cancel()
            model.refreshTracks()
            tracks = kind
        } label: {
            Label(title, systemImage: kind == .audio ? "speaker.wave.2" : "captions.bubble")
                .labelStyle(.iconOnly)
                .font(.system(size: 18, weight: .medium))
                .frame(width: 24, height: 24)
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.capsule)
        .controlSize(.large)
        .accessibilityLabel(title)
        .popover(isPresented: Binding(
            get: { tracks == kind },
            set: { if !$0, tracks == kind { tracks = nil } }
        ), attachmentAnchor: .rect(.bounds), arrowEdge: .bottom) {
            trackChoices(kind)
                .presentationCompactAdaptation(.popover)
        }
    }

    private func trackChoices(_ kind: TrackKind) -> some View {
        let sources = model.sourceTracks.filter {
            $0.Type == (kind == .audio ? "Audio" : "Subtitle") && $0.Index != nil
        }
        let count = sources.isEmpty
            ? (kind == .audio ? model.audioTracks.count : model.subtitleTracks.count + model.externalSubtitles.count)
            : sources.count
        return ScrollView {
            VStack(spacing: 0) {
                Group {
                    if kind == .subtitles {
                        trackChoice("Désactivés", selected: model.sourceTracks.isEmpty
                            ? !model.subtitleTracks.contains(where: \.selected)
                            : model.selectedSubtitleIndex == -1) {
                            if model.sourceTracks.isEmpty { model.selectSubtitle(nil) }
                            else { model.disableSourceSubtitles() }
                        }
                    }
                    ForEach(sources) { track in
                        trackChoice(track.label, selected: track.Index == (kind == .audio
                            ? model.selectedAudioIndex : model.selectedSubtitleIndex)) {
                            model.selectSourceTrack(track)
                        }
                    }
                    if model.sourceTracks.isEmpty {
                        if kind == .audio {
                            ForEach(model.audioTracks) { track in
                                trackChoice(track.label, selected: track.selected) { model.selectAudio(track.id) }
                            }
                        } else {
                            ForEach(model.subtitleTracks.filter { !model.isSidecar($0) }) { track in
                                trackChoice(track.label, selected: track.selected) { model.selectSubtitle(track.id) }
                            }
                            ForEach(model.externalSubtitles) { track in
                                trackChoice(track.title, selected: model.subtitleTracks.contains {
                                    $0.selected && model.isSidecar($0, index: track.id)
                                }) { model.selectExternalSubtitle(track) }
                            }
                        }
                    }
                }
                .disabled(model.changingTracks)
                if model.changingTracks {
                    ProgressView("Changement de piste…").padding(12)
                } else if count == 0, kind == .audio {
                    Text("Aucune piste audio disponible.").foregroundStyle(.secondary).padding(12)
                }
                if let error = model.trackError {
                    Text(error).font(.callout).foregroundStyle(.secondary).padding(12)
                }
            }
            .padding(6)
        }
        .frame(width: 320, height: min(240, CGFloat(max(1, count + (kind == .subtitles ? 1 : 0))) * 52
            + (model.changingTracks || model.trackError != nil ? 64 : 12)))
    }

    private func trackChoice(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            action()
            tracks = nil
        } label: {
            HStack(spacing: 12) {
                Text(title).multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
                if selected { Image(systemName: "checkmark").fontWeight(.semibold) }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(selected ? "Sélectionnée" : "")
    }

    private func switchEpisode(_ episode: MediaItem?, automatic: Bool = false) {
        guard let episode, !switching else { return }
        switching = true
        hideTask?.cancel()
        model.close()
        episodeTask = Task { @MainActor in
            await model.waitUntilReported()
            guard !Task.isCancelled else { return }
            onEpisode(.jellyfin(episode, start: automatic ? 0 : episode.resumeSeconds))
        }
    }

    private func setControlsVisible(_ visible: Bool) {
        guard controls != visible else { return }
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.18)) {
            controls = visible
        }
    }

    private func pauseWithoutPictureInPicture() {
        // AVKit starts automatic PiP during the foreground/background transition.
        // Give that handoff time to finish before falling back to a normal pause.
        backgroundTask?.cancel()
        backgroundTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(800))
            guard !Task.isCancelled, scenePhase == .background,
                  !model.engine.isPictureInPictureActive(),
                  !model.engine.isPictureInPictureStarting else { return }
            model.engine.pause()
        }
    }

    private func toggleControls() {
        if controls {
            hideTask?.cancel()
            setControlsVisible(false)
        } else {
            reveal()
        }
    }

    private func reveal() {
        setControlsVisible(true)
        hideTask?.cancel()
        hideTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(5))
            guard !Task.isCancelled, model.error == nil, !scrubbing, tracks == nil else { return }
            setControlsVisible(false)
        }
    }
    private func time(_ seconds: Double) -> String {
        let n = Int(max(0, seconds.isFinite ? seconds : 0))
        return n >= 3600 ? String(format: "%d:%02d:%02d", n / 3600, n / 60 % 60, n % 60) : String(format: "%d:%02d", n / 60, n % 60)
    }
}

private struct MobileVideoSurface: UIViewRepresentable {
    let layer: AVSampleBufferDisplayLayer
    func makeUIView(context: Context) -> Surface { Surface(video: layer) }
    func updateUIView(_ uiView: Surface, context: Context) {}
    final class Surface: UIView {
        let video: AVSampleBufferDisplayLayer
        init(video: AVSampleBufferDisplayLayer) {
            self.video = video
            super.init(frame: .zero)
            backgroundColor = .black
            clipsToBounds = true
            layer.addSublayer(video)
        }
        required init?(coder: NSCoder) { fatalError("Not supported") }
        override func layoutSubviews() {
            super.layoutSubviews()
            CATransaction.begin(); CATransaction.setDisableActions(true)
            video.frame = bounds
            CATransaction.commit()
        }
    }
}
