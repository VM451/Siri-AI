import Foundation
import SwiftData

enum PersistenceController {
    static let cloudKitContainerIdentifier = "iCloud.com.nitiphoom.siriai"

    static func makeContainer(isStoredInMemoryOnly: Bool = false) -> ModelContainer {
        let schema = Schema([Conversation.self, Message.self, Attachment.self])
        if isStoredInMemoryOnly {
            return makeInMemoryContainer(schema: schema)
        }
        let cloudConfiguration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            cloudKitDatabase: .private(cloudKitContainerIdentifier)
        )
        do {
            return try ModelContainer(for: schema, configurations: [cloudConfiguration])
        } catch {
            let localConfiguration = ModelConfiguration(
                schema: schema,
                isStoredInMemoryOnly: false,
                cloudKitDatabase: .none
            )
            do {
                return try ModelContainer(for: schema, configurations: [localConfiguration])
            } catch {
                preconditionFailure("Siri AI could not create its SwiftData store: \(error)")
            }
        }
    }

    static func makeInMemoryContainer(schema: Schema = Schema([Conversation.self, Message.self, Attachment.self])) -> ModelContainer {
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            preconditionFailure("Siri AI could not create its in-memory test store: \(error)")
        }
    }
}
