import SwiftUI

struct InlineMarkdownText: View {
    let markdown: String

    var body: some View {
        if var attributed = attributedMarkdown {
            for run in attributed.runs {
                if run.link != nil {
                    attributed[run.range].foregroundColor = .primary
                    attributed[run.range].underlineStyle = .single
                }
            }
            return Text(attributed)
        }
        return Text(markdown)
    }

    private var attributedMarkdown: AttributedString? {
        try? AttributedString(
            markdown: markdown,
            options: AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        )
    }
}
