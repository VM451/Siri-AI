import SwiftUI

struct CodeBlockView: View {
    let language: String
    let code: String
    let copyAction: () -> Void

    private var displayLanguage: String {
        switch language.lowercased() {
        case "python": return "Python"
        case "json": return "JSON"
        case "": return "Code"
        default: return language
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.small) {
            HStack {
                Text(displayLanguage)
                    .font(AppFonts.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button(action: copyAction) {
                    HStack(spacing: AppSpacing.xSmall) {
                        Text("Copy")
                        Image(systemName: "doc.on.doc")
                    }
                    .font(AppFonts.caption)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
            }
            SyntaxHighlighter.highlighted(code, language: language)
                .font(AppFonts.code)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(AppSpacing.large)
        .background(AppColors.codeFill, in: RoundedRectangle(cornerRadius: AppSizes.radiusXLarge, style: .continuous))
    }
}
