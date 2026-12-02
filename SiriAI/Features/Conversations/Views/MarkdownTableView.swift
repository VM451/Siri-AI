import SwiftUI
import AppKit

struct MarkdownTableView: View {
    let rows: [[String]]

    var body: some View {
        let widths = columnWidths()
        VStack(spacing: 0) {
            if let header = rows.first {
                rowView(header, widths: widths, isHeader: true, striped: false)
            }
            ForEach(Array(rows.dropFirst().enumerated()), id: \.offset) { index, row in
                rowView(row, widths: widths, isHeader: false, striped: index.isMultiple(of: 2))
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: AppSizes.radiusMedium, style: .continuous))
    }

    private func rowView(_ row: [String], widths: [CGFloat], isHeader: Bool, striped: Bool) -> some View {
        HStack(spacing: 0) {
            ForEach(Array(row.enumerated()), id: \.offset) { index, cell in
                InlineMarkdownText(markdown: cell)
                    .font(isHeader ? AppFonts.tableHeader : AppFonts.tableCell)
                    .fontWeight(isHeader ? .bold : .regular)
                    .textCase(isHeader ? .uppercase : .none)
                    .foregroundStyle(.primary)
                    .frame(width: widths.indices.contains(index) ? max(widths[index] - AppSpacing.large * 2, 0) : nil, alignment: .leading)
                    .padding(.horizontal, AppSpacing.large)
                    .padding(.vertical, isHeader ? AppSpacing.medium : AppSpacing.large + AppSpacing.xxSmall)
            }
        }
        .background(!isHeader && striped ? AppColors.tableStripe : Color.clear)
    }
    private func columnWidths() -> [CGFloat] {
        guard let columnCount = rows.map(\.count).max(), columnCount > 0 else { return [] }
        let padding = AppSpacing.large
        let weights = (0..<columnCount).map { column in
            rows.reduce(CGFloat.zero) { widest, row in
                guard row.indices.contains(column) else { return widest }
                let cell = row[column]
                let isHeader = row == rows.first
                let plain = plainText(cell, uppercased: isHeader)
                let weight: NSFont.Weight = isHeader || cell.contains("**") ? .bold : .regular
                let font = NSFont.systemFont(ofSize: 15, weight: weight)
                let width = (plain as NSString).size(withAttributes: [.font: font]).width
                return max(widest, width)
            } + padding
        }
        let total = weights.reduce(0, +)
        guard total > 0 else { return Array(repeating: AppSizes.chatContentWidth / CGFloat(columnCount), count: columnCount) }
        let biased = weights.enumerated().map { index, weight in
            weight * (index == 0 ? 1.07 : index == 1 ? 0.93 : 0.99)
        }
        let biasedTotal = biased.reduce(0, +)
        return biased.map { $0 * AppSizes.chatContentWidth / biasedTotal }
    }

    private func plainText(_ markdown: String, uppercased: Bool) -> String {
        var text = markdown
            .replacingOccurrences(of: "**", with: "")
            .replacingOccurrences(of: "`", with: "")
        text = text.replacingOccurrences(of: "\\[([^\\]]+)\\]\\([^\\)]*\\)", with: "$1", options: .regularExpression)
        return uppercased ? text.uppercased() : text
    }
}
