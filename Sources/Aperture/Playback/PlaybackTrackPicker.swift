import ApertureCore
import SwiftUI

struct PlaybackTrackPicker: View {
    @ObservedObject var model: PlaybackModel
    let kind: PlayerScreen.TrackPicker
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 20) {
            Text(kind == .audio ? "Langue audio" : "Sous-titres")
                .font(.title2.bold()).padding(.top, 30)
            List {
                if !model.sourceTracks.isEmpty {
                    if kind == .subtitles {
                        row("Désactivés", selected: model.selectedSubtitleIndex == -1) {
                            model.disableSourceSubtitles()
                        }
                    }
                    ForEach(model.sourceTracks.filter { $0.Type == (kind == .audio ? "Audio" : "Subtitle") && $0.Index != nil }) { track in
                        row(track.label, detail: model.loadingSubtitle == track.Index ? "Chargement…" : "", selected: track.Index == (kind == .audio ? model.selectedAudioIndex : model.selectedSubtitleIndex)) {
                            model.selectSourceTrack(track)
                        }
                    }
                } else if kind == .audio {
                    if model.audioTracks.isEmpty {
                        Text("Aucune piste audio disponible.").foregroundStyle(.secondary)
                    }
                    ForEach(model.audioTracks) { track in
                        row(track.label, detail: track.detail, selected: track.selected) {
                            model.selectAudio(track.id)
                        }
                    }
                    if model.audioTracks.count == 1 {
                        Text("Une seule piste audio est disponible dans ce flux.")
                            .font(.callout).foregroundStyle(.secondary)
                    }
                } else {
                    row("Désactivés", selected: !model.subtitleTracks.contains(where: \.selected)) {
                        model.selectSubtitle(nil)
                    }
                    ForEach(model.subtitleTracks.filter { !model.isSidecar($0) }) { track in
                        row(track.label, detail: track.detail, selected: track.selected) {
                            model.selectSubtitle(track.id)
                        }
                    }
                    ForEach(model.externalSubtitles) { track in
                        row(track.title,
                            detail: model.loadingSubtitle == track.id ? "Chargement…" : "",
                            selected: model.subtitleTracks.contains { $0.selected && model.isSidecar($0, index: track.id) }) {
                            model.selectExternalSubtitle(track)
                        }
                    }
                    if model.subtitleTracks.isEmpty && model.externalSubtitles.isEmpty {
                        Text("Aucun sous-titre disponible pour ce média.").foregroundStyle(.secondary)
                    }
                    if let error = model.trackError { Text(error).font(.callout).foregroundStyle(.secondary) }
                }
            }
            .scrollClipDisabled()
            .disabled(model.changingTracks)
            if model.changingTracks { ProgressView("Changement de piste…") }
            if let error = model.trackError { Text(error).font(.callout).foregroundStyle(.secondary) }
            Button("Terminé") { dismiss() }.padding(.bottom, 30)
        }
        .padding(.horizontal, 40)
        .frame(width: 720, height: 720)
        .padding(.horizontal, 20)
        .onExitCommand { dismiss() }
    }

    private func row(_ title: String, detail: String = "", selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    Text(title)
                    if !detail.isEmpty { Text(detail).font(.callout).foregroundStyle(.secondary) }
                }
                Spacer()
                Image(systemName: "checkmark").opacity(selected ? 1 : 0)
            }
        }
        .accessibilityValue(selected ? "Sélectionnée" : "")
    }
}
