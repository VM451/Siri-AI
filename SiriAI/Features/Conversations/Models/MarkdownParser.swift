import Foundation

enum MarkdownParser {
    static func parse(_ markdown: String) -> [MarkdownBlock] {
        let lines = markdown.components(separatedBy: .newlines)
        var blocks: [MarkdownBlock] = []
        var paragraph: [String] = []
        var index = 0

        func flushParagraph() {
            guard !paragraph.isEmpty else { return }
            blocks.append(.paragraph(paragraph.joined(separator: "\n")))
            paragraph = []
        }

        while index < lines.count {
            let line = lines[index]
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty {
                flushParagraph()
                index += 1
                continue
            }
            if trimmed.hasPrefix("```") {
                flushParagraph()
                let language = String(trimmed.dropFirst(3)).trimmingCharacters(in: .whitespaces)
                var codeLines: [String] = []
                index += 1
                while index < lines.count && !lines[index].trimmingCharacters(in: .whitespaces).hasPrefix("```") {
                    codeLines.append(lines[index])
                    index += 1
                }
                blocks.append(.code(language: language, code: codeLines.joined(separator: "\n")))
                index += 1
                continue
            }
            if trimmed == "$$" {
                flushParagraph()
                var math: [String] = []
                index += 1
                while index < lines.count && lines[index].trimmingCharacters(in: .whitespaces) != "$$" {
                    math.append(lines[index])
                    index += 1
                }
                blocks.append(.math(math.joined(separator: "\n")))
                index += 1
                continue
            }
            if trimmed.hasPrefix("|") {
                flushParagraph()
                var rows: [[String]] = []
                while index < lines.count && lines[index].trimmingCharacters(in: .whitespaces).hasPrefix("|") {
                    let row = lines[index].split(separator: "|", omittingEmptySubsequences: true).map { $0.trimmingCharacters(in: .whitespaces) }
                    if !row.allSatisfy({ $0.allSatisfy { $0 == "-" || $0 == " " || $0 == ":" } }) { rows.append(row) }
                    index += 1
                }
                blocks.append(.table(rows: rows))
                continue
            }
            if trimmed == "---" || trimmed == "***" {
                flushParagraph()
                blocks.append(.divider)
                index += 1
                continue
            }
            if trimmed.hasPrefix(">") {
                flushParagraph()
                blocks.append(.quote(String(trimmed.dropFirst()).trimmingCharacters(in: .whitespaces)))
                index += 1
                continue
            }
            if let level = headingLevel(trimmed) {
                flushParagraph()
                blocks.append(.heading(level: level, text: String(trimmed.dropFirst(level)).trimmingCharacters(in: .whitespaces)))
                index += 1
                continue
            }
            if trimmed.hasPrefix("- [x]") || trimmed.hasPrefix("- [ ]") {
                flushParagraph()
                blocks.append(.task(checked: trimmed.hasPrefix("- [x]"), text: String(trimmed.dropFirst(5)).trimmingCharacters(in: .whitespaces)))
                index += 1
                continue
            }
            if isBullet(trimmed) {
                flushParagraph()
                let indent = max(0, line.count - line.trimmingCharacters(in: .whitespaces).count)
                blocks.append(.bullet(text: String(trimmed.dropFirst(2)), indent: indent / 2))
                index += 1
                continue
            }
            if let numbered = numberedItem(trimmed) {
                flushParagraph()
                blocks.append(.numbered(number: numbered.0, text: numbered.1))
                index += 1
                continue
            }
            paragraph.append(trimmed)
            index += 1
        }
        flushParagraph()
        return blocks
    }

    private static func headingLevel(_ line: String) -> Int? {
        if line.hasPrefix("### ") { return 3 }
        if line.hasPrefix("## ") { return 2 }
        if line.hasPrefix("# ") { return 1 }
        return nil
    }

    private static func isBullet(_ line: String) -> Bool {
        line.hasPrefix("- ") || line.hasPrefix("• ")
    }

    private static func numberedItem(_ line: String) -> (Int, String)? {
        guard let dot = line.firstIndex(of: ".") else { return nil }
        let prefix = line[..<dot]
        guard let number = Int(prefix) else { return nil }
        return (number, String(line[line.index(after: dot)...]).trimmingCharacters(in: .whitespaces))
    }
}
