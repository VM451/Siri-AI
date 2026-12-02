import Foundation
import ArchonFull
import ArchonMemoryProxima
import ArchonMemory
import ArchonAgent
import ArchonConnect
import ArchonComputerUse
import ArchonAutomation

extension ArchonRuntime {
    func memoryStats() async throws -> ArchonMemoryStats {
        let settings = ArchonSettingsStore.snapshot()
        let client = try await memory(cloudSync: settings.memoryCloudSync)
        async let memories = client.getAll(userId: "local-user").count
        async let recall = client.recall(userId: "local-user", limit: 500).count
        async let entities = client.getEntities(userId: "local-user").count
        async let relations = client.getRelations(userId: "local-user").count
        return try await ArchonMemoryStats(
            memories: memories,
            recallMessages: recall,
            entities: entities,
            relations: relations,
            proximaIndexed: proximaIndex == nil ? nil : proximaIndex?.count
        )
    }

    @discardableResult
    func rebuildProximaIndex() async throws -> String {
        let settings = ArchonSettingsStore.snapshot()
        _ = try await memory(cloudSync: settings.memoryCloudSync)
        guard let store = memoryVectorStore else { throw ArchonMemoryError.invalidConfiguration("Memory vector store is not initialized.") }
        let embedder = ArchonMemory.AppleFoundationModelProvider()
        let adapter = try ProximaVectorIndexAdapter(dimension: embedder.vectorDimension)
        let report = try await adapter.migrate(from: store, ceiling: .standard)
        proximaIndex = adapter
        let root = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("SiriAI", isDirectory: true)
        try? await adapter.persist(to: root.appendingPathComponent("proxima-index.json"), ceiling: .standard)
        return "Indexed \(report.indexed) vectors (\(report.skipped) skipped, \(report.bytes) bytes)."
    }

    func proximaSearch(_ query: String) async throws -> [String] {
        guard let proximaIndex else { return ["Proxima index has not been built yet."] }
        let vector = try await ArchonMemory.AppleFoundationModelProvider().embed(text: query)
        let client = try await memory(cloudSync: ArchonSettingsStore.snapshot().memoryCloudSync)
        let allowed = Set(try await client.getAll(userId: "local-user").map(\.id))
        let matches = try await proximaIndex.search(VectorIndexQuery(vector: vector, limit: 8, allowedIDs: allowed))
        var lines: [String] = []
        for match in matches {
            if let item = try await client.get(id: match.id) {
                lines.append("\(String(format: "%.3f", match.similarity)) — \(item.memory)")
            }
        }
        return lines.isEmpty ? ["No Proxima matches."] : lines
    }

    private func automationScheduler() async throws -> AutomationScheduler {
        if let automationScheduler { return automationScheduler }
        let root = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("SiriAI/Automation", isDirectory: true)
        let store = try FileAutomationStore(directory: root)
        let runtime = self
        let scheduler = AutomationScheduler(store: store, handlers: [
            "memory.maintenance": ClosureAutomationHandler { _ in
                try await runtime.performMemoryMaintenance()
            }
        ])
        automationScheduler = scheduler
        await scheduler.start()
        return scheduler
    }

    private func performMemoryMaintenance() async throws -> String {
        let settings = ArchonSettingsStore.snapshot()
        let client = try await memory(cloudSync: settings.memoryCloudSync)
        if settings.memoryCloudSync { try await client.sync() }
        let count = try await client.getAll(userId: "local-user").count
        return "Memory maintenance completed: \(count) local memories."
    }

    @discardableResult
    func scheduleMemoryMaintenance(hours: Double = 24) async throws -> String {
        let scheduler = try await automationScheduler()
        let job = AutomationJob(
            name: "Memory maintenance",
            actionKey: "memory.maintenance",
            payloadJSON: "{}",
            trigger: .repeating(every: max(1, hours) * 3600)
        )
        let scheduled = try await scheduler.schedule(job)
        return "Scheduled '\(scheduled.name)' every \(Int(max(1, hours))) hour(s)."
    }

    func automationDescriptions() async throws -> [String] {
        let scheduler = try await automationScheduler()
        let jobs = try await scheduler.allJobs()
        if jobs.isEmpty { return ["No durable automation jobs scheduled."] }
        return jobs.map { job in
            let next = job.nextRunAt?.formatted(date: .abbreviated, time: .shortened) ?? "not scheduled"
            return "\(job.name) — \(job.status.rawValue), runs: \(job.runCount), next: \(next)"
        }
    }

    func automationRunDescriptions() async throws -> [String] {
        let scheduler = try await automationScheduler()
        let runs = try await scheduler.runs(limit: 20)
        if runs.isEmpty { return ["No automation runs yet."] }
        return runs.map { run in
            "\(run.startedAt.formatted(date: .omitted, time: .standard)) — \(run.status.rawValue): \(run.output ?? run.error ?? run.reason)"
        }
    }

    func processAutomationNow() async throws {
        let scheduler = try await automationScheduler()
        await scheduler.processDueJobs()
    }

    func connectMCP(endpointString: String) async throws -> ArchonMCPStatus {
        guard let endpoint = URL(string: endpointString), endpoint.scheme != nil else {
            throw ArchonNetworkPolicyError.invalidURL
        }
        if endpoint.scheme == "http" {
            try ArchonNetworkPolicy.localDevelopment.validate(endpoint)
        } else {
            try ArchonNetworkPolicy.publicInternet.validate(endpoint)
        }
        if let mcpClient { await mcpClient.disconnect(timeout: 2) }
        let transport = MCPTransportFactory.makeCustomTransport(endpoint: endpoint)
        let client = MCPClient(transport: transport, auditSink: auditSink)
        do {
            try await client.connect()
            mcpClient = client
        } catch {
            await client.disconnect(timeout: 2)
            throw error
        }
        return await mcpStatus(endpoint: endpoint.absoluteString)
    }

    func disconnectMCP() async {
        await mcpClient?.disconnect(timeout: 2)
        mcpClient = nil
    }

    func mcpStatus(endpoint: String = "") async -> ArchonMCPStatus {
        guard let mcpClient else {
            return ArchonMCPStatus(connected: false, endpoint: endpoint, transportSummary: "Not connected", tools: [], resources: [], prompts: [])
        }
        let descriptor = MCPTransportFactory.descriptor(for: .custom, endpoint: URL(string: endpoint) ?? URL(string: "https://invalid.local")!)
        return ArchonMCPStatus(
            connected: true,
            endpoint: endpoint,
            transportSummary: descriptor.summary,
            tools: await mcpClient.tools().map { "\($0.name) — \($0.risk.rawValue)/\($0.trust.rawValue)" },
            resources: await mcpClient.resources().map(\.uri),
            prompts: await mcpClient.prompts().map(\.name)
        )
    }

    func computerUseStatus() async throws -> ArchonComputerUseStatus {
        let controller = try await computerUseController()
        let actions = await controller.availableActions().map { "\($0.id) — \($0.risk.rawValue)" }
        let elements = (try? await controller.observe().elements.map { "\($0.role): \($0.label)" }) ?? []
        let state = await controller.state.rawValue
        return ArchonComputerUseStatus(state: state, actions: actions, elements: elements, lastResult: nil)
    }

    func runComputerUseAction(id: String) async throws -> String {
        let controller = try await computerUseController()
        let result = try await controller.execute(actionID: id)
        return result.message.isEmpty ? "Action \(result.actionID) completed." : result.message
    }

    private func computerUseController() throws -> ComputerUseController {
        if let computerController { return computerController }
        let controller = ComputerUseController(
            observationProvider: SiriSemanticObservationProvider(),
            permissionPolicy: ReadOnlyComputerUsePolicy(),
            auditSink: auditSink
        )
        computerController = controller
        return controller
    }

    func registerComputerUseActions() async {
        let controller = try? await computerUseController()
        guard let controller else { return }
        _ = await controller.register(SemanticAction(
            id: "app.inspect",
            description: "Inspect the Siri AI semantic surface",
            risk: .read,
            execute: {
                SemanticActionResult(actionID: "app.inspect", succeeded: true, message: "Observed the Siri AI semantic surface.")
            }
        ))
        _ = await controller.register(SemanticAction(
            id: "app.focusComposer",
            description: "Move focus to the composer",
            risk: .navigate,
            execute: {
                NotificationCenter.default.post(name: .archonFocusComposer, object: nil)
                return SemanticActionResult(actionID: "app.focusComposer", succeeded: true, message: "Composer focus requested.")
            }
        ))
    }

    func auditDescriptions() async -> [String] {
        await auditSink.recent().map { event in
            "\(event.createdAt.formatted(date: .omitted, time: .standard)) — \(event.category)/\(event.action): \(event.outcome)"
        }
    }

    func captureScreenAttachment() async throws -> AIAttachment {
        #if os(macOS)
        let capturer = ScreenCaptureKitFrameCapturer()
        try await capturer.start(framesPerSecond: 1, maximumDimension: 1600)
        defer { Task { await capturer.stop() } }
        var iterator = capturer.frames.makeAsyncIterator()
        guard let frame = try await iterator.next() else {
            throw ScreenCaptureError.noDisplay
        }
        await capturer.stop()
        return AIAttachment(fileName: "Screen Capture.png", contentTypeIdentifier: "public.png", data: frame.data)
        #else
        throw ScreenCaptureError.noDisplay
        #endif
    }
}
