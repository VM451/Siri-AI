import Foundation

enum IntelligenceRouter {
    static let cloudCharacterThreshold = 900

    static func choose(prompt: String, hasAttachments: Bool, onDeviceAvailable: Bool, cloudAvailable: Bool) -> IntelligenceRoute {
        let wantsCloud = hasAttachments || prompt.count > cloudCharacterThreshold || asksForComplexReasoning(prompt)
        if wantsCloud && cloudAvailable { return .privateCloud }
        if onDeviceAvailable { return .onDevice }
        if cloudAvailable { return .privateCloud }
        return .unavailable
    }

    private static func asksForComplexReasoning(_ prompt: String) -> Bool {
        let lowered = prompt.lowercased()
        return ["analyze", "reason", "compare", "summarize this document", "write code", "markdown table"].contains { lowered.contains($0) }
    }
}
