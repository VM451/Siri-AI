import Foundation

struct ConversationTurn: Sendable, Equatable {
    let role: MessageRole
    let content: String
}
