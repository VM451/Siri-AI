import Foundation

struct ConversationSection: Identifiable {
    let title: String
    let conversations: [Conversation]

    var id: String { title }
}
