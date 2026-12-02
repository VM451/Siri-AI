import Foundation
import SwiftData

@MainActor
enum LegacySampleDataCleanup {
    private static let cleanupKey = "SiriAI.LegacySampleDataCleanup.v1"

    private static let legacyTitles: Set<String> = [
        "Formatting capability test",
        "Implementing Siri and Apple Intelligence with code",
        "AI tutoring options around $20",
        "Receipt for Percy and Duna eyewear",
        "Scandal expert definition",
        "Actors' ages in image",
        "Age of D",
        "Man Vs Baby Rotten Tomatoes score",
        "The Silent Hour Rotten Tomatoes score"
    ]

    static func removeLegacySampleDataIfNeeded(in context: ModelContext, defaults: UserDefaults = .standard) {
        guard !defaults.bool(forKey: cleanupKey) else { return }
        let conversations = (try? context.fetch(FetchDescriptor<Conversation>())) ?? []
        var changed = false

        for conversation in conversations where legacyTitles.contains(conversation.title) {
            let messages = conversation.messages ?? []
            let seededMessages = messages.filter { isLegacySeededMessage($0, conversationTitle: conversation.title) }
            let seededIDs = Set(seededMessages.map(\.id))

            for message in seededMessages {
                context.delete(message)
                changed = true
            }

            let remainingMessages = messages.filter { !seededIDs.contains($0.id) }
            if remainingMessages.isEmpty {
                context.delete(conversation)
                changed = true
            } else if !seededMessages.isEmpty {
                retitle(conversation, using: remainingMessages)
                changed = true
            }
        }

        if changed {
            do {
                try context.save()
            } catch {
                return
            }
        }
        defaults.set(true, forKey: cleanupKey)
    }

    private static func isLegacySeededMessage(_ message: Message, conversationTitle: String) -> Bool {
        let content = message.content
        switch (conversationTitle, message.role) {
        case ("Formatting capability test", .user):
            return content.hasPrefix("Please run a formatting capability test.")
                || content == "Reply with exactly the word READY and nothing else."
        case ("Formatting capability test", .assistant):
            return content.hasPrefix("Here is the formatting capability test demonstrating the requested styles.")
                || content == "READY"
        case ("Implementing Siri and Apple Intelligence with code", .user):
            return content == "How do I implement Siri and Apple Intelligence with code?"
        case ("Implementing Siri and Apple Intelligence with code", .assistant):
            return content.hasPrefix("To integrate your app natively with Siri and Apple Intelligence")
        case ("AI tutoring options around $20", .user):
            return content == "What AI tutoring options are around $20 a month?"
        case ("AI tutoring options around $20", .assistant):
            return content.hasPrefix("If you are looking for AI tutoring options around $20 a month")
        case ("Receipt for Percy and Duna eyewear", .user):
            return content == "What does this receipt say?"
        case ("Receipt for Percy and Duna eyewear", .assistant):
            return content.hasPrefix("This Top Charoen Optical receipt details a transaction")
        case ("Scandal expert definition", .user):
            return content == "What is a scandal expert?"
        case ("Scandal expert definition", .assistant):
            return content == "It is unclear what you are referring to as a \"scandal expert.\""
        case ("Actors' ages in image", .user):
            return content == "How old are the actors in this image?"
        case ("Actors' ages in image", .assistant):
            return content.hasPrefix("Based on the actors in the image, Nicholas Hoult")
        case ("Age of D", .user):
            return content == "How old is D?"
        case ("Age of D", .assistant):
            return content == "Jack Lowden is 36 years old."
        case ("Man Vs Baby Rotten Tomatoes score", .user):
            return content == "What is Man Vs Baby's Rotten Tomatoes score?"
        case ("Man Vs Baby Rotten Tomatoes score", .assistant):
            return content.hasPrefix("The series Man Vs Baby has a critics' score")
        case ("The Silent Hour Rotten Tomatoes score", .user):
            return content == "What is The Silent Hour's Rotten Tomatoes score?"
        case ("The Silent Hour Rotten Tomatoes score", .assistant):
            return content.hasPrefix("The film The Silent Hour has a Tomatometer score")
        default:
            return false
        }
    }

    private static func retitle(_ conversation: Conversation, using messages: [Message]) {
        let firstUserText = messages
            .sorted { $0.createdAt < $1.createdAt }
            .first { $0.role == .user }?
            .content
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let firstUserText, !firstUserText.isEmpty else { return }
        conversation.title = String(firstUserText.prefix(64))
    }
}
