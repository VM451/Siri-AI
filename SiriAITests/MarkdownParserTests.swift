import Testing
@testable import SiriAI

struct MarkdownParserTests {
    @Test func parsesReferenceMarkdownBlocks() {
        let blocks = MarkdownParser.parse(MarkdownTestContent.formattingAnswer)
        #expect(blocks.contains(.heading(level: 1, text: "Heading 1")))
        #expect(blocks.contains { if case .table = $0 { return true }; return false })
        #expect(blocks.contains { if case .code(let language, _) = $0 { return language == "python" }; return false })
        #expect(blocks.contains { if case .math = $0 { return true }; return false })
    }

    @Test func parsesTasksAndNumberedItems() {
        let blocks = MarkdownParser.parse("- [x] Done\n- [ ] Todo\n1. First")
        #expect(blocks.contains(.task(checked: true, text: "Done")))
        #expect(blocks.contains(.task(checked: false, text: "Todo")))
        #expect(blocks.contains(.numbered(number: 1, text: "First")))
    }
}
