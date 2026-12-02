import Foundation

enum MarkdownBlock: Equatable {
    case heading(level: Int, text: String)
    case paragraph(String)
    case bullet(text: String, indent: Int)
    case numbered(number: Int, text: String)
    case task(checked: Bool, text: String)
    case table(rows: [[String]])
    case code(language: String, code: String)
    case quote(String)
    case divider
    case math(String)
}
