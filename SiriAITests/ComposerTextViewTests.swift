import AppKit
import Testing
@testable import SiriAI

@MainActor
struct ComposerTextViewTests {
    @Test func returnKeySubmitsComposer() {
        let view = ComposerNSTextView()
        var submitted = false
        view.onSubmit = { submitted = true }

        view.doCommand(by: #selector(NSText.insertNewline(_:)))

        #expect(submitted)
    }
}
