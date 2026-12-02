import Foundation
import SwiftData

@MainActor
@Observable
final class ConversationListViewModel {
    enum DisplayMode: String, CaseIterable, Sendable {
        case grid
        case list
    }

    var conversations: [Conversation] = []
    var selectedConversationID: UUID?
    var displayMode: DisplayMode = .list
    var searchText = ""
    var isSearchVisible = false
    var isDisplayMenuPresented = false

    private var modelContext: ModelContext?

    var selectedConversation: Conversation? {
        guard let selectedConversationID else { return nil }
        return conversations.first { $0.id == selectedConversationID }
    }

    var visibleConversations: [Conversation] {
        let sorted = conversations.sorted { $0.updatedAt > $1.updatedAt }
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return sorted }
        return sorted.filter { conversation in
            conversation.title.localizedCaseInsensitiveContains(query)
                || (conversation.messages ?? []).contains { $0.content.localizedCaseInsensitiveContains(query) }
        }
    }

    var sections: [ConversationSection] {
        let calendar = Calendar.current
        let now = Date()
        var buckets: [(title: String, conversations: [Conversation])] = [
            ("Today", []), ("Previous 7 Days", []), ("Previous 30 Days", []), ("Older", [])
        ]
        for conversation in visibleConversations {
            if calendar.isDateInToday(conversation.updatedAt) {
                buckets[0].conversations.append(conversation)
            } else if let days = calendar.dateComponents([.day], from: conversation.updatedAt, to: now).day, days <= 7 {
                buckets[1].conversations.append(conversation)
            } else if let days = calendar.dateComponents([.day], from: conversation.updatedAt, to: now).day, days < 30 {
                buckets[2].conversations.append(conversation)
            } else {
                buckets[3].conversations.append(conversation)
            }
        }
        return buckets.filter { !$0.conversations.isEmpty }.map { ConversationSection(title: $0.title, conversations: $0.conversations) }
    }

    func attach(context: ModelContext) {
        guard modelContext == nil else { return }
        modelContext = context
        reload()
    }

    func reload() {
        guard let modelContext else { return }
        let descriptor = FetchDescriptor<Conversation>(sortBy: [SortDescriptor(\.updatedAt, order: .reverse)])
        conversations = (try? modelContext.fetch(descriptor)) ?? []
    }

    func createConversation() {
        guard let modelContext else { return }
        let conversation = Conversation()
        modelContext.insert(conversation)
        try? modelContext.save()
        reload()
        selectedConversationID = conversation.id
    }

    func select(_ conversation: Conversation) {
        selectedConversationID = conversation.id
    }


    func delete(_ conversation: Conversation) {
        guard let modelContext else { return }
        if selectedConversationID == conversation.id { selectedConversationID = nil }
        modelContext.delete(conversation)
        try? modelContext.save()
        reload()
    }

    func preview(for conversation: Conversation) -> String {
        guard let latest = (conversation.messages ?? []).sorted(by: { $0.createdAt < $1.createdAt }).last else { return "" }
        return Self.markdownPlainText(latest.content)
    }

    static func markdownPlainText(_ markdown: String) -> String {
        var text = markdown.replacingOccurrences(
            of: #"\[([^\]]+)\]\([^\)]+\)"#,
            with: "$1",
            options: .regularExpression
        )
        text = text
            .components(separatedBy: .newlines)
            .map { line in
                var value = line.trimmingCharacters(in: .whitespaces)
                value = value.replacingOccurrences(of: #"^#{1,6}\s+"#, with: "", options: .regularExpression)
                value = value.replacingOccurrences(of: #"^>\s*"#, with: "", options: .regularExpression)
                value = value.replacingOccurrences(of: #"^[-*+]\s+(\[[ xX]\]\s+)?"#, with: "", options: .regularExpression)
                value = value.replacingOccurrences(of: #"^\d+\.\s+"#, with: "", options: .regularExpression)
                return value
            }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        for marker in ["***", "**", "~~", "__", "`", "*", "_"] {
            text = text.replacingOccurrences(of: marker, with: "")
        }
        return text.replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func firstImageAttachment(in conversation: Conversation) -> Attachment? {
        (conversation.messages ?? []).flatMap { $0.attachments ?? [] }.first(where: \.isImage)
    }
}
