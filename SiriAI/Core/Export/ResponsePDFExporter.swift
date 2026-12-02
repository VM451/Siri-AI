import AppKit
import CoreGraphics
import CoreText
import Foundation

enum ResponsePDFExporter {
    static func pdfFileURL(title: String, content: String) throws -> URL {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("SiriAISharedResponses", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let sanitizedTitle = title.replacingOccurrences(of: "/", with: "-")
        let sanitized = sanitizedTitle.isEmpty ? "Siri AI Response" : sanitizedTitle
        let url = directory.appendingPathComponent(sanitized).appendingPathExtension("pdf")
        try pdfData(title: title, content: content).write(to: url, options: .atomic)
        return url
    }

    static func pdfData(title: String, content: String) throws -> Data {
        let pageSize = CGSize(width: 612, height: 792)
        let margin: CGFloat = 56
        var mediaBox = CGRect(origin: .zero, size: pageSize)
        let output = NSMutableData()
        guard let consumer = CGDataConsumer(data: output as CFMutableData) else {
            throw CocoaError(.fileWriteUnknown)
        }
        let info: [String: Any] = [
            kCGPDFContextTitle as String: title,
            kCGPDFContextCreator as String: "Siri AI"
        ]
        guard let context = CGContext(consumer: consumer, mediaBox: &mediaBox, info as CFDictionary) else {
            throw CocoaError(.fileWriteUnknown)
        }

        let text = NSMutableAttributedString(string: title, attributes: [
            .font: NSFont.boldSystemFont(ofSize: 18),
            .foregroundColor: NSColor.black
        ])
        text.append(NSAttributedString(string: "\n\n" + content, attributes: [
            .font: NSFont.systemFont(ofSize: 12),
            .foregroundColor: NSColor.black
        ]))
        let framesetter = CTFramesetterCreateWithAttributedString(text)
        var location = 0
        let textRect = CGRect(
            x: margin,
            y: margin,
            width: pageSize.width - margin * 2,
            height: pageSize.height - margin * 2
        )

        while location < text.length {
            let pageInfo = [kCGPDFContextMediaBox as String: mediaBox] as CFDictionary
            context.beginPDFPage(pageInfo)
            context.saveGState()
            context.translateBy(x: 0, y: pageSize.height)
            context.scaleBy(x: 1, y: -1)
            let path = CGPath(rect: textRect, transform: nil)
            let frame = CTFramesetterCreateFrame(framesetter, CFRange(location: location, length: 0), path, nil)
            CTFrameDraw(frame, context)
            let visible = CTFrameGetVisibleStringRange(frame)
            context.restoreGState()
            context.endPDFPage()
            guard visible.length > 0 else { break }
            location += visible.length
        }
        context.closePDF()
        return output as Data
    }
}
