import SwiftUI

enum SyntaxHighlighter {
    static func highlighted(_ code: String, language: String) -> Text {
        var output = Text("")
        let lines = code.components(separatedBy: .newlines)
        for (index, line) in lines.enumerated() {
            if index > 0 { output = output + Text("\n") }
            output = output + highlightedLine(line, language: language)
        }
        return output
    }

    private static func highlightedLine(_ line: String, language: String) -> Text {
        switch language.lowercased() {
        case "python": return pythonLine(line)
        case "json": return jsonLine(line)
        default: return Text(line).foregroundStyle(AppColors.syntaxPlain)
        }
    }

    private static func pythonLine(_ line: String) -> Text {
        var remaining = Substring(line)
        var output = Text("")
        for keyword in ["def", "return"] where remaining.hasPrefix(keyword) || remaining.trimmingCharacters(in: .whitespaces).hasPrefix(keyword) {
            let leading = remaining.prefix(while: { $0 == " " })
            output = output + Text(String(leading)).foregroundStyle(AppColors.syntaxPlain)
            remaining = remaining.dropFirst(leading.count)
            output = output + Text(keyword).foregroundStyle(AppColors.syntaxKeyword)
            remaining = remaining.dropFirst(keyword.count)
            break
        }
        if let quote = remaining.firstIndex(of: "\"") {
            output = output + Text(String(remaining[..<quote])).foregroundStyle(AppColors.syntaxPlain)
            let tail = remaining[quote...]
            if let end = tail.dropFirst().firstIndex(of: "\"") {
                let stringEnd = tail.index(after: end)
                output = output + Text(String(tail[..<stringEnd])).foregroundStyle(AppColors.syntaxString)
                output = output + Text(String(tail[stringEnd...])).foregroundStyle(AppColors.syntaxPlain)
            } else {
                output = output + Text(String(tail)).foregroundStyle(AppColors.syntaxString)
            }
        } else {
            output = output + Text(String(remaining)).foregroundStyle(AppColors.syntaxPlain)
        }
        return output
    }

    private static func jsonLine(_ line: String) -> Text {
        var output = Text("")
        var insideString = false
        var current = ""
        for character in line {
            if character == "\"" {
                current.append(character)
                if insideString {
                    output = output + Text(current).foregroundStyle(AppColors.syntaxString)
                    current = ""
                    insideString = false
                } else {
                    output = output + Text(current.dropLast()).foregroundStyle(AppColors.syntaxPlain)
                    current = "\""
                    insideString = true
                }
            } else {
                current.append(character)
            }
        }
        if !current.isEmpty { output = output + Text(current).foregroundStyle(insideString ? AppColors.syntaxString : AppColors.syntaxPlain) }
        return output
    }
}
