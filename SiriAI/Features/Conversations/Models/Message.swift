import Foundation
import SwiftData

@Model
final class Message {
    var id: UUID = UUID()
    var roleRaw: String = MessageRole.user.rawValue
    var content: String = ""
    var createdAt: Date = Date()
    var modelRouteRaw: String?
    var conversation: Conversation?

    @Relationship(deleteRule: .cascade, inverse: \Attachment.message)
    var attachments: [Attachment]? = []

    init(
        id: UUID = UUID(),
        role: MessageRole,
        content: String,
        createdAt: Date = Date(),
        conversation: Conversation? = nil,
        modelRoute: IntelligenceRoute? = nil
    ) {
        self.id = id
        self.roleRaw = role.rawValue
        self.content = content
        self.createdAt = createdAt
        self.conversation = conversation
        self.modelRouteRaw = modelRoute?.rawValue
        self.attachments = []
    }

    var role: MessageRole {
        MessageRole(rawValue: roleRaw) ?? .assistant
    }
}
