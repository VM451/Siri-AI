import Foundation
import SwiftData

@Model
final class Attachment {
    var id: UUID = UUID()
    var fileName: String = ""
    var contentTypeIdentifier: String = "public.data"
    @Attribute(.externalStorage) var data: Data?
    var message: Message?

    init(
        id: UUID = UUID(),
        fileName: String = "",
        contentTypeIdentifier: String = "public.data",
        data: Data? = nil,
        message: Message? = nil
    ) {
        self.id = id
        self.fileName = fileName
        self.contentTypeIdentifier = contentTypeIdentifier
        self.data = data
        self.message = message
    }

    var isImage: Bool {
        contentTypeIdentifier == "public.image" || contentTypeIdentifier.hasPrefix("public.jpeg") || contentTypeIdentifier.hasPrefix("public.png")
    }
}
