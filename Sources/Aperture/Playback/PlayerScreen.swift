import SwiftUI
import AVFoundation

struct PlaybackRequest: Identifiable {
    let id = UUID()
    let item: MediaItem?
    let start: Double
    static var sample: PlaybackRequest { PlaybackRequest(item: nil, start: 0) }
    static func jellyfin(_ item: MediaItem, start: Double) -> PlaybackRequest { PlaybackRequest(item: item, start: start) }
}

@MainActor
final class PlaybackReporter {
    private var tail: Task<Void, Never>?
    private let queue: PlaybackReportQueue
    init(client: JellyfinClient, playback: PreparedPlayback) {
        queue = PlaybackReportQueue { report in
            do { try await client.report(report.kind.rawValue, playback: playback, seconds: report.seconds, paused: report.paused) }
            catch { Logger.shared.log("Playback report failed; a later event may retry the position", type: "Warn") }
            if report.kind == .stop {
                do { try await client.stopEncoding(playback) }
                catch { Logger.shared.log("Could not stop the server encoding session", type: "Warn") }
            }
        }
    }

    func waitUntilIdle() async {
        await tail?.value
        await queue.waitUntilIdle()
    }

    func enqueue(_ kind: String, seconds: Double, paused: Bool) {
        guard let reportKind = PlaybackReport.Kind(rawValue: kind) else { return }
        let report = PlaybackReport(reportKind, seconds: seconds, paused: paused)
        let previous = tail
        tail = Task { [queue] in
            await previous?.value
            await queue.enqueue(report)
        }
    }
}

final class PlaybackModel: NSObject, ObservableObject, PlayerEngineDelegate {
    let engine = MPVPlayerEngine()
    @Published var automaticZoomActive = false
    @Published private(set) var zoomedToFill = false
    private var zoomChosen = false
    @Published var position: Double = 0
    @Published var duration: Double = 0
    @Published var paused = false
    @Published var loading = true
    @Published var error: String?
    @Published var ended = false
    @Published var title = ""
    @Published var audioTracks: [PlaybackTrack] = []
    @Published var subtitleTracks: [PlaybackTrack] = []
    @Published var externalSubtitles: [ExternalSubtitle] = []
    @Published var sourceTracks: [MediaStream] = []
    @Published var selectedAudioIndex: Int?
    @Published var selectedSubtitleIndex: Int?
    @Published var changingTracks = false
    private var trackSwitchTask: Task<Void, Never>?
    @Published var trackError: String?
    @Published var loadingSubtitle: Int?
    @Published private(set) var previousEpisode: MediaItem?
    @Published private(set) var nextEpisode: MediaItem?
    private var neighborsTask: Task<Void, Never>?
    @Published private(set) var activeSegment: MediaSegment?
    private var segments: [MediaSegment] = []
    private var preferences = PlaybackPreferences()
    private var skipPolicy = SegmentSkipPolicy()
    private var readyToSeek = false
    @Published private(set) var diagnosticLines: [String] = []
    private var diagnosticReadInFlight = false
    private var lastDiagnosticRead = Date.distantPast
    private var segmentTask: Task<Void, Never>?
    private var subtitleTask: Task<Void, Never>?
    private var subtitleFiles: [Int: URL] = [:]
    private let subtitleDirectory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
    private var trackGeneration = 0
    private var closed = false
    private var started = false
    private var appliedAudioPreference = false
    private var appliedSubtitlePreference = false
    private var prepared: PreparedPlayback?
    private var client: JellyfinClient?
    private var reporter: PlaybackReporter?
    private var onPlaybackClosed: (@MainActor (Task<Void, Never>) -> Void)?
    private var lastReport: TimeInterval = 0

    @MainActor
    func open(_ request: PlaybackRequest, client: JellyfinClient?, preferences: PlaybackPreferences,
              onPlaybackClosed: (@MainActor (Task<Void, Never>) -> Void)? = nil) async {
        self.preferences = preferences
        self.onPlaybackClosed = request.item == nil ? nil : onPlaybackClosed
        engine.delegate = self
        self.client = client
        position = request.start
        do {
            let url: URL
            var headers: [String: String] = [:]
            var autoplay = true
            if let item = request.item, let client {
                title = item.title
                let stream = try await client.prepare(item, startSeconds: request.start, preferences: preferences)
                try Task.checkCancellation()
                prepared = stream
                sourceTracks = stream.mediaStreams
                selectedAudioIndex = stream.audioStreamIndex
                selectedSubtitleIndex = stream.subtitleStreamIndex
                externalSubtitles = stream.externalSubtitles
                reporter = PlaybackReporter(client: client, playback: stream)
                url = stream.url
                headers = stream.headers
                if item.Type == "Episode" {
                    neighborsTask = Task { @MainActor [weak self] in
                        do {
                            let neighbors = try await client.episodeNeighbors(for: item)
                            try Task.checkCancellation()
                            guard let self, !self.closed else { return }
                            self.previousEpisode = neighbors.previous
                            self.nextEpisode = neighbors.next
                        } catch { /* Episode navigation is optional; the current video keeps playing. */ }
                    }
                }
                // Optional metadata must never delay starting the video or interrupt it.
                segmentTask = Task { @MainActor [weak self] in
                    do {
                        let segments = try await client.segments(itemID: item.Id)
                        try Task.checkCancellation()
                        guard let self, !self.closed else { return }
                        self.segments = segments
                        self.updateActiveSegment()
                    } catch {
                        // Missing permissions/plugins or a network failure simply leave no skip button.
                        // Keep a useful signal without exposing the request or credentials.
                        if !Task.isCancelled { Logger.shared.log("Media segment metadata could not be loaded", type: "Warn") }
                    }
                }
            } else {
                title = "Découvrir Aperture"
                guard let bundled = Bundle.main.url(forResource: "sample", withExtension: "mp4") else { throw ApertureError.invalidResponse }
                url = bundled
                #if DEBUG
                if ProcessInfo.processInfo.arguments.contains("--demo-segments") {
                    autoplay = false
                    segments = [MediaSegment(kind: .recap, start: 0, end: 4),
                                MediaSegment(kind: .intro, start: 4, end: 8),
                                MediaSegment(kind: .outro, start: 8, end: 19)].compactMap { $0 }
                }
                #endif
            }
            guard !closed else { return }
            paused = !autoplay
            try engine.start()
            engine.setSubtitleScale(preferences.subtitleSize.scale)
            engine.setNowPlayingMetadata(["title": title])
            engine.loadVideo(config: VideoLoadConfig(url: url, headers: headers, startPosition: request.start, autoplay: autoplay,
                cacheEnabled: "auto", cacheSeconds: 8, demuxerMaxBytes: 32, demuxerMaxBackBytes: 8))
        } catch {
            guard !Task.isCancelled, !closed else { return }
            self.error = AppModel.message(error)
            loading = false
        }
    }

    @MainActor
    func close() {
        guard !closed else { return }
        closed = true
        subtitleTask?.cancel()
        trackSwitchTask?.cancel()
        segmentTask?.cancel()
        neighborsTask?.cancel()
        if started, let reporter {
            reporter.enqueue("/Stopped", seconds: position, paused: paused)
            // Register synchronously before dismissing, so the detail/home cannot
            // read progression before the final report and encoding teardown finish.
            let reporting = Task { @MainActor in await reporter.waitUntilIdle() }
            onPlaybackClosed?(reporting)
        }
        else if let prepared, let client {
            Task { try? await client.stopEncoding(prepared) }
        }
        onPlaybackClosed = nil
        engine.delegate = nil
        engine.shutdown()
        try? FileManager.default.removeItem(at: subtitleDirectory)
        UIApplication.shared.isIdleTimerDisabled = false
    }

    @MainActor
    func waitUntilReported() async { await reporter?.waitUntilIdle() }

    func toggle() { guard !closed else { return }; paused ? engine.play() : engine.pause() }
    func seek(_ offset: Double) {
        guard duration > 0, !closed else { return }
        // Relative commands accumulate in mpv, even between two progress callbacks.
        engine.seekBy(offset: offset)
        // Do not report the requested target as the actual landed position.
    }

    private func updateActiveSegment() {
        guard !closed else { return }
        let decision = skipPolicy.evaluate(segments: segments, position: position, duration: duration,
            preferences: preferences, canSkipAutomatically: readyToSeek && engine.intendedPlayState && !paused && !loading && error == nil)
        if activeSegment != decision.button { activeSegment = decision.button }
        if let segment = decision.automatic {
            // Consumed before seeking: delayed position events cannot trigger a loop.
            engine.seekTo(position: segment.end, exact: true)
        }
    }

    func skipSegment() {
        guard !closed, !loading, let segment = activeSegment,
              preferences.skipMode(for: segment.kind) == .button,
              segment.start <= position, position < segment.end, segment.end <= duration else { return }
        engine.seekTo(position: segment.end, exact: true)
        // Progress and Jellyfin reports use the actual landing position from the engine.
    }

    func refreshDiagnostics() {
        guard preferences.showDiagnostics, !closed, !diagnosticReadInFlight,
              Date().timeIntervalSince(lastDiagnosticRead) >= 1 else { return }
        diagnosticReadInFlight = true
        lastDiagnosticRead = Date()
        engine.getTechnicalInfo { [weak self] info in
            DispatchQueue.main.async {
                guard let self, !self.closed else { return }
                self.diagnosticReadInFlight = false
                self.diagnosticLines = PlaybackDiagnostic.lines(method: self.prepared?.method,
                    quality: self.preferences.quality, info: info)
            }
        }
    }

    @MainActor
    func refreshTracks() {
        guard !closed else { return }
        trackGeneration += 1
        let generation = trackGeneration
        engine.getAudioTracks { [weak self] records in
            let tracks = records.compactMap { PlaybackTrack(properties: $0) }
            DispatchQueue.main.async {
                guard let self, !self.closed, self.trackGeneration == generation else { return }
                self.audioTracks = tracks
                if !self.appliedAudioPreference, !tracks.isEmpty {
                    self.appliedAudioPreference = true
                    if let prepared = self.prepared, prepared.method == "DirectPlay",
                       let track = tracks.first(where: { $0.ffIndex == prepared.audioStreamIndex }), !track.selected {
                        self.engine.setAudioTrack(track.id)
                        self.refreshTracks()
                    }
                }
            }
        }
        engine.getSubtitleTracks { [weak self] records in
            let tracks = records.compactMap { PlaybackTrack(properties: $0) }
            DispatchQueue.main.async {
                guard let self, !self.closed, self.trackGeneration == generation else { return }
                self.subtitleTracks = tracks
                if !self.appliedSubtitlePreference, let prepared = self.prepared {
                    if prepared.subtitleIsBurnedIn {
                        self.appliedSubtitlePreference = true
                        self.engine.disableSubtitles()
                    } else if prepared.subtitleStreamIndex == -1 {
                        self.appliedSubtitlePreference = true
                        self.engine.disableSubtitles()
                    } else if let index = prepared.subtitleStreamIndex {
                        if let external = self.externalSubtitles.first(where: { $0.id == index }) {
                            self.appliedSubtitlePreference = true
                            self.selectExternalSubtitle(external)
                        } else if prepared.method == "DirectPlay", let track = tracks.first(where: { $0.ffIndex == index }) {
                            self.appliedSubtitlePreference = true
                            self.engine.setSubtitleTrack(track.id)
                            self.refreshTracks()
                        }
                    }
                }
            }
        }
    }

    @MainActor
    func selectAudio(_ id: Int) {
        appliedAudioPreference = true
        guard !closed, audioTracks.contains(where: { $0.id == id }) else { return }
        engine.setAudioTrack(id)
        refreshTracks()
    }

    @MainActor
    func selectSubtitle(_ id: Int?) {
        guard !closed else { return }
        appliedSubtitlePreference = true
        subtitleTask?.cancel(); loadingSubtitle = nil; trackError = nil
        if let id {
            guard subtitleTracks.contains(where: { $0.id == id }) else { return }
            engine.setSubtitleTrack(id)
        } else { engine.disableSubtitles() }
        refreshTracks()
    }

    @MainActor
    func selectSourceTrack(_ track: MediaStream) {
        guard let index = track.Index, let prepared, !changingTracks, !closed else { return }
        if track.Type == "Audio" {
            if selectedAudioIndex == index { return }
            if prepared.method == "DirectPlay", let native = audioTracks.first(where: { $0.ffIndex == index }) {
                selectedAudioIndex = index
                selectAudio(native.id)
            } else { renegotiate(audio: index, subtitle: selectedSubtitleIndex ?? -1) }
        } else if track.Type == "Subtitle" {
            if !prepared.subtitleIsBurnedIn {
                if let external = externalSubtitles.first(where: { $0.id == index }) {
                    selectExternalSubtitle(external)
                    return
                }
                if prepared.method == "DirectPlay", let native = subtitleTracks.first(where: { $0.ffIndex == index }) {
                    selectedSubtitleIndex = index
                    selectSubtitle(native.id)
                    return
                }
            }
            renegotiate(audio: selectedAudioIndex, subtitle: index)
        }
    }

    @MainActor
    func disableSourceSubtitles() {
        guard !changingTracks, !closed else { return }
        if prepared?.subtitleIsBurnedIn == true {
            renegotiate(audio: selectedAudioIndex, subtitle: -1)
        } else {
            selectedSubtitleIndex = -1
            selectSubtitle(nil)
        }
    }

    @MainActor
    private func renegotiate(audio: Int?, subtitle: Int) {
        guard let old = prepared, let client, !closed, !changingTracks else { return }
        changingTracks = true
        trackError = nil
        let wasPaused = paused
        let resumePosition = position
        engine.pause()
        trackSwitchTask = Task { @MainActor [weak self] in
            guard let self else { return }
            var replacement: PreparedPlayback?
            do {
                let stream = try await client.prepare(old.item, startSeconds: resumePosition,
                    preferences: preferences, mediaSourceID: old.mediaSourceID,
                    audioStreamIndex: audio, subtitleStreamIndex: subtitle)
                replacement = stream
                try Task.checkCancellation()
                guard !closed else { throw CancellationError() }
                // Finish the old server session before loading the replacement.
                reporter?.enqueue("/Stopped", seconds: resumePosition, paused: true)
                await reporter?.waitUntilIdle()
                try Task.checkCancellation()
                guard !closed else { throw CancellationError() }
                subtitleTask?.cancel()
                loadingSubtitle = nil
                trackGeneration += 1
                prepared = stream
                sourceTracks = stream.mediaStreams
                externalSubtitles = stream.externalSubtitles
                selectedAudioIndex = stream.audioStreamIndex
                selectedSubtitleIndex = stream.subtitleStreamIndex
                audioTracks = []
                subtitleTracks = []
                appliedAudioPreference = false
                appliedSubtitlePreference = false
                started = false
                readyToSeek = false
                loading = true
                reporter = PlaybackReporter(client: client, playback: stream)
                engine.loadVideo(config: VideoLoadConfig(url: stream.url, headers: stream.headers,
                    startPosition: resumePosition, autoplay: !wasPaused, cacheEnabled: "auto",
                    cacheSeconds: 8, demuxerMaxBytes: 32, demuxerMaxBackBytes: 8), force: true)
                changingTracks = false
            } catch {
                if let replacement { try? await client.stopEncoding(replacement) }
                guard !closed, !Task.isCancelled else { return }
                changingTracks = false
                trackError = "Le changement de piste a échoué. Réessayez."
                if !wasPaused { engine.play() }
            }
        }
    }

    func isSidecar(_ track: PlaybackTrack, index: Int? = nil) -> Bool {
        guard let filename = track.externalFilename else { return false }
        let files = index.flatMap { subtitleFiles[$0] }.map { [$0] } ?? (index == nil ? Array(subtitleFiles.values) : [])
        return files.contains { filename == $0.path || filename == $0.absoluteString }
    }

    @MainActor
    func selectExternalSubtitle(_ subtitle: ExternalSubtitle) {
        appliedSubtitlePreference = true
        guard !closed, let client else { return }
        subtitleTask?.cancel(); trackError = nil
        if let loaded = subtitleTracks.first(where: { isSidecar($0, index: subtitle.id) }) {
            selectedSubtitleIndex = subtitle.id
            selectSubtitle(loaded.id)
            return
        }
        loadingSubtitle = subtitle.id
        subtitleTask = Task { @MainActor [weak self] in
            guard let self else { return }
            do {
                let data = try await client.subtitleData(subtitle)
                try Task.checkCancellation()
                guard !self.closed else { return }
                try FileManager.default.createDirectory(at: self.subtitleDirectory, withIntermediateDirectories: true)
                let file = self.subtitleDirectory.appendingPathComponent("\(subtitle.id).\(subtitle.fileExtension)")
                try data.write(to: file, options: .atomic)
                self.subtitleFiles[subtitle.id] = file
                self.engine.addSubtitleFile(url: file.path, select: true)
                self.selectedSubtitleIndex = subtitle.id
                self.loadingSubtitle = nil
                self.refreshTracks()
            } catch {
                guard !Task.isCancelled, !self.closed else { return }
                self.loadingSubtitle = nil
                self.trackError = "Ces sous-titres n’ont pas pu être chargés. Réessayez ou choisissez une autre piste."
            }
        }
    }

    func setManualZoom(_ zoomed: Bool) {
        zoomChosen = true
        automaticZoomActive = false
        zoomedToFill = zoomed
        engine.setZoomedToFill(zoomed)
    }

    private func applyAutomaticZoom() {
        guard preferences.autoZoomFourByThree, !zoomChosen else { return }
        engine.getTechnicalInfo { [weak self] info in
            let aspect = info["displayAspect"] as? Double ?? 0
            Task { @MainActor [weak self] in
                guard let self, !self.closed, !self.zoomChosen, aspect > 0 else { return }
                self.zoomChosen = true
                self.automaticZoomActive = PlaybackPreferences.isFourByThree(displayAspect: aspect)
                self.zoomedToFill = self.automaticZoomActive
                self.engine.setZoomedToFill(self.automaticZoomActive)
            }
        }
    }

    func engine(_ engine: TransportEngine, didLoad config: VideoLoadConfig) { }
    func engine(_ engine: TransportEngine, didUpdateProgress position: Double, duration: Double, cacheSeconds: Double) {
        guard !closed, position.isFinite, duration.isFinite else { return }
        self.position = max(0, position); self.duration = max(0, duration)
        updateActiveSegment()
        Task { @MainActor [weak self] in
            guard let self, !self.closed else { return }
            if !self.started {
                self.started = true
                self.lastReport = Date.timeIntervalSinceReferenceDate
                self.reporter?.enqueue("", seconds: self.position, paused: self.paused)
            } else if Date.timeIntervalSinceReferenceDate - self.lastReport >= 10 {
                self.lastReport = Date.timeIntervalSinceReferenceDate
                self.reporter?.enqueue("/Progress", seconds: self.position, paused: self.paused)
            }
        }
    }
    func engine(_ engine: TransportEngine, didChangePause isPaused: Bool) {
        guard !closed else { return }
        paused = isPaused
        updateActiveSegment()
        UIApplication.shared.isIdleTimerDisabled = !isPaused
        Task { @MainActor [weak self] in
            guard let self, self.started, !self.closed else { return }
            self.reporter?.enqueue("/Progress", seconds: self.position, paused: isPaused)
        }
    }
    func engine(_ engine: TransportEngine, didChangeLoading isLoading: Bool) {
        guard !closed else { return }
        loading = isLoading
        updateActiveSegment()
        if !isLoading { refreshDiagnostics() }
    }
    func engine(_ engine: TransportEngine, didBecomeReadyToSeek ready: Bool) {
        if ready { applyAutomaticZoom() }
        readyToSeek = ready
        updateActiveSegment()
    }
    func engine(_ engine: TransportEngine, didBecomeTracksReady ready: Bool) {
        if ready { Task { @MainActor [weak self] in self?.refreshTracks(); self?.refreshDiagnostics() } }
    }
    func engine(_ engine: TransportEngine, didChangePictureInPicture isActive: Bool) { }
    func engine(_ engine: TransportEngine, didFailWithError message: String) {
        guard !closed else { return }
        error = "La lecture a été interrompue. Vérifiez le média et la connexion au serveur."
        loading = false
        UIApplication.shared.isIdleTimerDisabled = false
    }
    func engine(_ engine: TransportEngine, didDetectHDRMode mode: HDRMode, fps: Double) { }
    func engineDidReachEnd(_ engine: TransportEngine) {
        guard !closed else { return }
        ended = true
        if duration > 0 { position = duration }
        UIApplication.shared.isIdleTimerDisabled = false
    }
}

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
