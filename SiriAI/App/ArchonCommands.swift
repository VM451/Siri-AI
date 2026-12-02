import SwiftUI

struct ArchonCommands: Commands {
    @Environment(\.openSettings) private var openSettings

    var body: some Commands {
        CommandMenu("Archon") {
            Button("Archon Settings…") {
                openSettings()
            }
            .keyboardShortcut(",", modifiers: [.command, .option])

            Divider()

            Button("Capture Screen Context") {
                NotificationCenter.default.post(name: .archonCaptureScreen, object: nil)
            }
            .keyboardShortcut("s", modifiers: [.command, .option])

            Button("Focus Composer") {
                NotificationCenter.default.post(name: .archonFocusComposer, object: nil)
            }
            .keyboardShortcut("k", modifiers: [.command, .option])

            Divider()

            Button("Run Semantic Inspect Action") {
                Task {
                    await ArchonRuntime.shared.registerComputerUseActions()
                    _ = try? await ArchonRuntime.shared.runComputerUseAction(id: "app.inspect")
                }
            }
        }
    }
}
