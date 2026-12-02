import Foundation
import Testing
@testable import SiriAI

@MainActor
struct ConversationListViewModelTests {

    @Test func previewStripsMarkdownSyntax() {
        let preview = ConversationListViewModel.markdownPlainText(MarkdownTestContent.formattingAnswer)
        #expect(preview.hasPrefix("Here is the formatting capability test demonstrating the requested styles. Heading 1 Heading 2 HEADING 3 This sentence showcases bold, italic, bold italic, strikethrough, and inline code formatting."))
        #expect(!preview.contains("#"))
        #expect(!preview.contains("**"))
        #expect(!preview.contains("`"))
    }

    @Test func firstImageAttachmentIgnoresNonImageAttachments() throws {
        let container = PersistenceController.makeInMemoryContainer()
        let context = container.mainContext
        let viewModel = ConversationListViewModel()
        let conversation = Conversation(title: "Attachments")
        let message = Message(role: .user, content: "Files", conversation: conversation)
        let document = Attachment(fileName: "notes.txt", contentTypeIdentifier: "public.text", data: Data("notes".utf8), message: message)
        let image = Attachment(fileName: "photo.png", contentTypeIdentifier: "public.png", data: Data([0x89, 0x50, 0x4E, 0x47]), message: message)
        context.insert(conversation)
        context.insert(message)
        context.insert(document)
        context.insert(image)
        try context.save()

        #expect(viewModel.firstImageAttachment(in: conversation)?.id == image.id)
    }

    @Test func searchFiltersTitlesAndMessages() throws {
        let container = PersistenceController.makeInMemoryContainer()
        let context = container.mainContext
        let viewModel = ConversationListViewModel()
        let conversation = Conversation(title: "Receipt review")
        let message = Message(role: .assistant, content: "Eyewear receipt", conversation: conversation)
        context.insert(conversation)
        context.insert(message)
        try context.save()
        viewModel.attach(context: context)
        viewModel.searchText = "eyewear"
        #expect(viewModel.visibleConversations.count == 1)
    }
}
