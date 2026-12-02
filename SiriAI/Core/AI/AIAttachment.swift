import Foundation

struct AIAttachment: Sendable, Equatable, Identifiable {
    let id: UUID
    let fileName: String
    let contentTypeIdentifier: String
    let data: Data
    let sourceURL: URL?

    init(id: UUID = UUID(), fileName: String, contentTypeIdentifier: String, data: Data, sourceURL: URL? = nil) {
        self.id = id
        self.fileName = fileName
        self.contentTypeIdentifier = contentTypeIdentifier
        self.data = data
        self.sourceURL = sourceURL
    }

    var isImage: Bool {
        contentTypeIdentifier == "public.image" || contentTypeIdentifier.contains("jpeg") || contentTypeIdentifier.contains("png") || contentTypeIdentifier.contains("heic")
    }
}
