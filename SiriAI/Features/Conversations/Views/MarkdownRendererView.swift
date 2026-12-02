import SwiftUI
import AppKit

struct MarkdownRendererView: View {
    let markdown: String

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.large) {
            ForEach(Array(MarkdownParser.parse(markdown).enumerated()), id: \.offset) { _, block in
                blockView(block)
            }
        }
        .font(AppFonts.message)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private func blockView(_ block: MarkdownBlock) -> some View {
        switch block {
        case .heading(let level, let text):
            InlineMarkdownText(markdown: text)
                .font(level == 1 ? AppFonts.heading1 : level == 2 ? AppFonts.heading2 : AppFonts.heading3)
                .fontWeight(level == 1 ? .bold : .semibold)
        case .paragraph(let text):
            InlineMarkdownText(markdown: text)
                .lineSpacing(AppSpacing.xSmall)
        case .bullet(let text, let indent):
            HStack(alignment: .firstTextBaseline, spacing: AppSpacing.medium) {
                Text(indent > 0 ? "◦" : "•")
                InlineMarkdownText(markdown: text)
            }
            .padding(.leading, indent > 0 ? AppSpacing.xLarge : 0)
        case .numbered(let number, let text):
            HStack(alignment: .firstTextBaseline, spacing: AppSpacing.medium) {
                Text("\(number)").foregroundStyle(.secondary)
                InlineMarkdownText(markdown: text)
            }
        case .task(let checked, let text):
            HStack(alignment: .firstTextBaseline, spacing: AppSpacing.medium) {
                Image(systemName: checked ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(checked ? .primary : .secondary)
                InlineMarkdownText(markdown: text)
            }
        case .table(let rows):
            MarkdownTableView(rows: rows)
        case .code(let language, let code):
            CodeBlockView(language: language, code: code) {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(code, forType: .string)
            }
        case .quote(let text):
            HStack(spacing: AppSpacing.medium) {
                Rectangle()
                    .fill(AppColors.separator)
                    .frame(width: AppSizes.ruleThickness)
                InlineMarkdownText(markdown: text)
            }
        case .divider:
            Divider()
        case .math(let latex):
            MathBlockView(latex: latex)
        }
    }
}
