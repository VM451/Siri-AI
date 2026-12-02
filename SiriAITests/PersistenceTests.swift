import Foundation
import SwiftData
import Testing
@testable import SiriAI

@MainActor
struct PersistenceTests {
    @Test func conversationMessagesCascade() throws {
        let container = PersistenceController.makeInMemoryContainer()
        let context = container.mainContext
        let conversation = Conversation()
        let message = Message(role: .user, content: "Hello", conversation: conversation)
        context.insert(conversation)
        context.insert(message)
        try context.save()
        #expect((conversation.messages ?? []).count == 1)
    }

    @Test func legacySampleCleanupRemovesSeededContentOnly() throws {
        let container = PersistenceController.makeInMemoryContainer()
        let context = container.mainContext
        let suiteName = "SiriAITests.LegacySampleCleanup"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)

        let sample = Conversation(title: "Age of D")
        let seededUser = Message(role: .user, content: "How old is D?", conversation: sample)
        let seededAssistant = Message(role: .assistant, content: "Jack Lowden is 36 years old.", conversation: sample)
        let realUser = Message(role: .user, content: "My actual question", conversation: sample)
        let unrelated = Conversation(title: "Real notes")
        let unrelatedMessage = Message(role: .user, content: "How old is D?", conversation: unrelated)
        context.insert(sample)
        context.insert(seededUser)
        context.insert(seededAssistant)
        context.insert(realUser)
        context.insert(unrelated)
        context.insert(unrelatedMessage)
        try context.save()

        LegacySampleDataCleanup.removeLegacySampleDataIfNeeded(in: context, defaults: defaults)
        let conversations = try context.fetch(FetchDescriptor<Conversation>())
        #expect(conversations.count == 2)
        let cleaned = try #require(conversations.first { $0.id == sample.id })
        #expect((cleaned.messages ?? []).count == 1)
        #expect(cleaned.messages?.first?.content == "My actual question")
        #expect(cleaned.title == "My actual question")
        let preserved = try #require(conversations.first { $0.id == unrelated.id })
        #expect((preserved.messages ?? []).count == 1)
    }


    @Test func legacySampleCleanupDeletesFullySeededConversation() throws {
        let container = PersistenceController.makeInMemoryContainer()
        let context = container.mainContext
        let suiteName = "SiriAITests.LegacySampleCleanup.Full"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)

        let sample = Conversation(title: "Age of D")
        let seededUser = Message(role: .user, content: "How old is D?", conversation: sample)
        let seededAssistant = Message(role: .assistant, content: "Jack Lowden is 36 years old.", conversation: sample)
        context.insert(sample)
        context.insert(seededUser)
        context.insert(seededAssistant)
        try context.save()

        LegacySampleDataCleanup.removeLegacySampleDataIfNeeded(in: context, defaults: defaults)
        #expect(try context.fetchCount(FetchDescriptor<Conversation>()) == 0)
    }

    @Test func responsePDFExporterCreatesValidPDF() throws {
        let data = try ResponsePDFExporter.pdfData(title: "Formatted response", content: String(repeating: "Formatted response text. ", count: 500))
        #expect(data.starts(with: Array("%PDF".utf8)))
        #expect(data.count > 1_000)
        let pdf = String(decoding: data, as: UTF8.self)
        #expect(pdf.contains("%%EOF"))
        let url = try ResponsePDFExporter.pdfFileURL(title: "Formatted response", content: "Formatted response")
        #expect(FileManager.default.fileExists(atPath: url.path))
        try? FileManager.default.removeItem(at: url)
    }
}
