import Foundation
import ArchonFull

struct ArchonMemoryStats: Sendable, Equatable {
    let memories: Int
    let recallMessages: Int
    let entities: Int
    let relations: Int
    let proximaIndexed: Int?
}

struct ArchonMCPStatus: Sendable, Equatable {
    let connected: Bool
    let endpoint: String
    let transportSummary: String
    let tools: [String]
    let resources: [String]
    let prompts: [String]
}

struct ArchonComputerUseStatus: Sendable, Equatable {
    let state: String
    let actions: [String]
    let elements: [String]
    let lastResult: String?
}

actor SiriArchonAuditSink: ArchonAuditSink {
    private var events: [ArchonAuditEvent] = []

    func record(_ event: ArchonAuditEvent) async {
        events.append(event)
        if events.count > 200 { events.removeFirst(events.count - 200) }
    }

    func recent(limit: Int = 30) -> [ArchonAuditEvent] {
        Array(events.suffix(limit)).reversed()
    }
}

struct SiriSemanticObservationProvider: ComputerUseObservationProvider {
    func captureSnapshot() async throws -> SemanticSnapshot {
        SemanticSnapshot(
            screenID: "siriai/main-window",
            elements: [
                SemanticElement(id: "composer.input", role: "textbox", label: "Ask Siri"),
                SemanticElement(id: "composer.attach", role: "button", label: "Add attachment"),
                SemanticElement(id: "composer.voice", role: "button", label: "Start voice input"),
                SemanticElement(id: "sidebar.newConversation", role: "button", label: "New conversation"),
                SemanticElement(id: "sidebar.search", role: "button", label: "Search conversations")
            ],
            revision: UInt64(Date().timeIntervalSince1970)
        )
    }
}

extension Notification.Name {
    static let archonFocusComposer = Notification.Name("ArchonFocusComposer")
    static let archonCaptureScreen = Notification.Name("ArchonCaptureScreen")
}
