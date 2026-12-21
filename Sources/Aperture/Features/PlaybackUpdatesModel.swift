import ApertureCore
import SwiftUI

/// Owned by one signed-in MainView. No timer, polling or cross-account cache.
@MainActor
final class PlaybackUpdatesModel: ObservableObject {
    @Published private(set) var revision = 0
    private var pendingReports: [UUID: Task<Void, Never>] = [:]

    func playbackClosed(reporting: Task<Void, Never>) {
        let id = UUID()
        pendingReports[id] = Task { @MainActor [weak self] in
            await reporting.value
            guard let self else { return }
            self.pendingReports[id] = nil
            self.revision += 1
        }
    }

    func waitForReports() async {
        let reports = Array(pendingReports.values)
        for report in reports { await report.value }
    }

    func returnedFromBackground() { revision += 1 }
    func userDataChanged() { revision += 1 }
}
