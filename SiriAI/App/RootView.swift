import AppKit
import SwiftUI

struct RootView: View {
    @State private var updateGate = UpdateGateService()

    var body: some View {
        ZStack {
            MainSplitView()
            if updateGate.state != .current {
                UpdateRequiredView(
                    state: updateGate.state,
                    retry: {
                        Task { await updateGate.checkIfNeeded(force: true) }
                    },
                    update: updateGate.openUpdateDestination
                )
            }
        }
        .task {
            await updateGate.checkIfNeeded()
            await AppleIntelligenceService.shared.prewarm()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            Task { await updateGate.checkIfNeeded() }
        }
    }
}
