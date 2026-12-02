import Foundation
import ArchonAgent

struct SiriAgentShowcaseState: AgentState {
    var prompt: String = ""
    var memoryContext: String = ""
    var answer: String = ""
    var route: String = ""
    var error: String = ""

    init() {}

    init(prompt: String) {
        self.prompt = prompt
        self.memoryContext = ""
        self.answer = ""
        self.route = ""
        self.error = ""
    }
}

enum SiriAgentShowcaseGraph {
    static func make(prompt: String) throws -> Graph<SiriAgentShowcaseState> {
        let builder = GraphBuilder<SiriAgentShowcaseState>()
        return try builder
            .addNode("retrieve-memory", description: "Retrieve relevant ArchonMemory memories") { state, _ in
                var next = state
                let memories = (try? await ArchonRuntime.shared.memorySearch(query: state.prompt)) ?? []
                next.memoryContext = memories.joined(separator: "\n")
                return .state(next)
            }
            .addNode("generate", description: "Generate with the active ArchonAgent provider") { state, _ in
                var next = state
                do {
                    let response = try await ArchonRuntime.shared.respond(prompt: state.prompt, attachments: [], history: [])
                    next.answer = response.content
                    next.route = response.route.rawValue
                } catch {
                    next.error = error.localizedDescription
                }
                return .state(next)
            }
            .addNode("summarize", description: "Record graph completion") { state, _ in
                var next = state
                if next.error.isEmpty {
                    next.answer += "\n\n---\n*Generated through the ArchonAgent checkpointed graph.*"
                }
                return .state(next)
            }
            .setEntryPoint("retrieve-memory")
            .addEdge(from: "retrieve-memory", to: "generate")
            .addEdge(from: "generate", to: "summarize")
            .compile(checkpointer: InMemoryCheckpointer(), maxRecursionDepth: 12)
    }
}
