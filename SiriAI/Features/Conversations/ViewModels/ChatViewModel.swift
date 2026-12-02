import Foundation
import SwiftData
import UniformTypeIdentifiers

@MainActor
@Observable
final class ChatViewModel {
    var inputText = ""
    var isResponding = false
    var errorMessage: String?
    var pendingAttachments: [AIAttachment] = []
    let voiceSession: VoiceSessionViewModel

    var isVoiceMode: Bool {
        get { voiceSession.isVisible }
        set {
            if !newValue {
                voiceSession.exitVoiceMode()
            }
        }
    }

    private let intelligenceService: AppleIntelligenceService
    private var responseTask: Task<Void, Never>?

    init(
        intelligenceService: AppleIntelligenceService = .shared,
        voiceSession: VoiceSessionViewModel? = nil
    ) {
        self.intelligenceService = intelligenceService
        self.voiceSession = voiceSession ?? VoiceSessionViewModel()
    }

    func startVoiceMode(conversation: Conversation, context: ModelContext) {
        voiceSession.enterVoiceMode { [weak self] utterance in
            self?.submitPrompt(utterance, attachments: [], conversation: conversation, context: context, fromVoice: true)
        }
    }

    func exitVoiceMode() {
        voiceSession.exitVoiceMode()
    }

    func send(conversation: Conversation, context: ModelContext) {
        let prompt = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !prompt.isEmpty || !pendingAttachments.isEmpty, !isResponding else { return }
        let attachments = pendingAttachments
        inputText = ""
        pendingAttachments = []
        submitPrompt(prompt, attachments: attachments, conversation: conversation, context: context, fromVoice: false)
    }

    func submitPrompt(
        _ prompt: String,
        attachments: [AIAttachment],
        conversation: Conversation,
        context: ModelContext,
        fromVoice: Bool
    ) {
        guard !prompt.isEmpty || !attachments.isEmpty else { return }
        if isResponding {
            responseTask?.cancel()
        }
        errorMessage = nil

        let userMessage = Message(role: .user, content: prompt, conversation: conversation)
        context.insert(userMessage)
        for attachment in attachments {
            let stored = Attachment(fileName: attachment.fileName, contentTypeIdentifier: attachment.contentTypeIdentifier, data: attachment.data, message: userMessage)
            context.insert(stored)
        }
        conversation.updatedAt = Date()
        do { try context.save() } catch { errorMessage = error.localizedDescription }

        let history = ((conversation.messages ?? []) + [userMessage]).sorted { $0.createdAt < $1.createdAt }.map {
            ConversationTurn(role: $0.role, content: $0.content)
        }
        isResponding = true
        responseTask?.cancel()
        responseTask = Task { @MainActor [weak self] in
            guard let self else { return }
            defer { self.isResponding = false }
            var spokenReply: String?
            do {
                let response = try await self.intelligenceService.respond(prompt: prompt, attachments: attachments, history: history)
                guard !Task.isCancelled else { return }
                let assistant = Message(role: .assistant, content: response.content, conversation: conversation, modelRoute: response.route)
                context.insert(assistant)
                if conversation.title == "New Conversation" {
                    conversation.title = self.makeTitle(from: prompt)
                }
                conversation.updatedAt = Date()
                try context.save()
                spokenReply = response.content
            } catch is CancellationError {
                return
            } catch {
                self.errorMessage = error.localizedDescription
                let assistant = Message(role: .assistant, content: error.localizedDescription, conversation: conversation, modelRoute: .unavailable)
                context.insert(assistant)
                conversation.updatedAt = Date()
                try? context.save()
                spokenReply = error.localizedDescription
            }
            if fromVoice || self.voiceSession.isVisible {
                self.voiceSession.handleResponseCompleted(assistantText: spokenReply)
            }
        }
    }

    func cancelResponse() {
        responseTask?.cancel()
        isResponding = false
    }

    func addAttachment(from url: URL) {
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url) else { return }
        let type = (try? url.resourceValues(forKeys: [.contentTypeKey]).contentType)?.identifier ?? UTType.data.identifier
        pendingAttachments.append(AIAttachment(fileName: url.lastPathComponent, contentTypeIdentifier: type, data: data, sourceURL: url))
    }

    func removeAttachment(_ attachment: AIAttachment) {
        pendingAttachments.removeAll { $0.id == attachment.id }
    }

    private func makeTitle(from prompt: String) -> String {
        let cleaned = prompt.replacingOccurrences(of: "\n", with: " ")
        if cleaned.count <= 48 { return cleaned.isEmpty ? "New Conversation" : cleaned }
        return String(cleaned.prefix(48)).trimmingCharacters(in: .whitespaces) + "…"
    }
}
