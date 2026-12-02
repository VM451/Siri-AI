import AppKit
import Foundation
import FoundationModels
import OSLog

enum AppleIntelligenceError: LocalizedError, Sendable {
    case unavailable

    var errorDescription: String? {
        switch self {
        case .unavailable:
            "Apple Intelligence is not available on this Mac yet. Enable Apple Intelligence and try again."
        }
    }
}

actor AppleIntelligenceService {
    static let shared = AppleIntelligenceService()
    private static let logger = Logger(subsystem: "com.nitiphoom.siriai.mac", category: "Intelligence")

    private let cloudModel = PrivateCloudComputeLanguageModel()

    func respond(prompt: String, attachments: [AIAttachment], history: [ConversationTurn]) async throws -> IntelligenceResponse {
        let route = chooseRoute(prompt: prompt, hasAttachments: !attachments.isEmpty)
        guard route != .unavailable else { throw AppleIntelligenceError.unavailable }
        Self.logger.log("Selected model route: \(route.rawValue, privacy: .public)")
        let session = makeSession(route: route)
        let contextualPrompt = makePrompt(prompt: prompt, attachments: attachments, history: history)
        let response = try await session.respond(to: contextualPrompt)
        return IntelligenceResponse(content: response.content, route: route)
    }

    func prewarm() {
        let route = chooseRoute(prompt: "", hasAttachments: false)
        guard route != .unavailable else { return }
        makeSession(route: route).prewarm()
    }

    private func chooseRoute(prompt: String, hasAttachments: Bool) -> IntelligenceRoute {
        let deviceAvailability = SystemLanguageModel.default.availability
        let onDeviceAvailable = deviceAvailability == .available
        Self.logger.log("Model availability onDevice=\(String(describing: deviceAvailability), privacy: .public) cloud=\(self.cloudModel.isAvailable, privacy: .public)")
        return IntelligenceRouter.choose(
            prompt: prompt,
            hasAttachments: hasAttachments,
            onDeviceAvailable: onDeviceAvailable,
            cloudAvailable: cloudModel.isAvailable
        )
    }

    private func makeSession(route: IntelligenceRoute) -> LanguageModelSession {
        let instructions = """
        You are Siri AI, a concise Apple-style assistant on macOS. Answer directly, preserve user privacy, and use polished Markdown structure when formatting helps.
        """
        switch route {
        case .privateCloud:
            return LanguageModelSession(model: cloudModel, instructions: instructions)
        case .onDevice, .unavailable:
            return LanguageModelSession(model: SystemLanguageModel.default, instructions: instructions)
        }
    }

    private func makePrompt(prompt: String, attachments: [AIAttachment], history: [ConversationTurn]) -> Prompt {
        let contextText = makeContextText(prompt: prompt, attachments: attachments, history: history)
        return Prompt {
            contextText
            for attachment in attachments {
                if let image = cgImage(for: attachment) {
                    FoundationModels.Attachment(image).label(attachment.fileName)
                }
            }
        }
    }

    private func makeContextText(prompt: String, attachments: [AIAttachment], history: [ConversationTurn]) -> String {
        var parts: [String] = []
        let relevantHistory = history.suffix(16)
        if !relevantHistory.isEmpty {
            let transcript = relevantHistory.map { turn in
                "\(turn.role == .user ? "User" : "Assistant"): \(turn.content)"
            }.joined(separator: "\n")
            parts.append("Conversation so far:\n\(transcript)")
        }
        let nonImageAttachments = attachments.filter { cgImage(for: $0) == nil }
        if !nonImageAttachments.isEmpty {
            let descriptions = nonImageAttachments.map { attachment in
                "- \(attachment.fileName) (\(attachment.contentTypeIdentifier), \(attachment.data.count) bytes)"
            }.joined(separator: "\n")
            parts.append("Attached non-image files supplied by the user. Use their names and types as context; file content access may be unavailable in this runtime:\n\(descriptions)")
        }
        parts.append("Current user request: \(prompt)")
        return parts.joined(separator: "\n\n")
    }

    private func cgImage(for attachment: AIAttachment) -> CGImage? {
        guard attachment.isImage else { return nil }
        return NSImage(data: attachment.data)?.cgImage(forProposedRect: nil, context: nil, hints: nil)
    }
}
