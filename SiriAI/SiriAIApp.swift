import SwiftUI
import SwiftData

@main
struct SiriAIApp: App {
    private let container = PersistenceController.makeContainer()

    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.light)
        }
        .modelContainer(container)
        .defaultSize(width: 1470, height: 834)
        .windowStyle(.hiddenTitleBar)
        .commands { ArchonCommands() }

        Settings {
            SettingsView()
        }
    }
}
