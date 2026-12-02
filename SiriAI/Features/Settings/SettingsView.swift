import AuthenticationServices
import ArchonFull
import SwiftUI

private enum ArchonSettingsSection: String, CaseIterable, Identifiable {
    case general = "General"
    case intelligence = "Intelligence"
    case agent = "Agent"
    case models = "Models"
    case memory = "Memory"
    case search = "Search"
    case sandbox = "Sandbox"
    case connect = "Connect"
    case automation = "Automation"
    case computerUse = "Computer Use"
    case privacy = "Privacy"
    case capabilities = "Capabilities"
    var id: String { rawValue }
}

struct SettingsView: View {
    @State private var authentication = AuthenticationViewModel()
    @State private var selection: ArchonSettingsSection? = .general

    var body: some View {
        NavigationSplitView {
            List(ArchonSettingsSection.allCases, selection: $selection) { section in
                Label(section.rawValue, systemImage: icon(for: section)).tag(section)
            }
            .listStyle(.sidebar)
            .frame(minWidth: 180)
        } detail: {
            Form { content(for: selection ?? .general) }
                .formStyle(.grouped)
                .frame(minWidth: 620, minHeight: 560)
        }
    }

    private func icon(for section: ArchonSettingsSection) -> String {
        switch section {
        case .general: "gearshape"
        case .intelligence: "brain"
        case .agent: "point.topology.arrowtriangle triangular"
        case .models: "shippingbox"
        case .memory: "memories"
        case .search: "magnifyingglass"
        case .sandbox: "cube.transparent"
        case .connect: "cable.connector"
        case .automation: "clock.arrow.2.circlepath"
        case .computerUse: "desktopcomputer"
        case .privacy: "lock.shield"
        case .capabilities: "checklist"
        }
    }

    @ViewBuilder
    private func content(for section: ArchonSettingsSection) -> some View {
        switch section {
        case .general: generalSection
        case .intelligence: ArchonIntelligenceSettings()
        case .agent: ArchonAgentSettings()
        case .models: Section("ArchonModels") { ModelLibraryView().frame(minHeight: 430) }
        case .memory: ArchonMemorySettings()
        case .search: ArchonSearchSettings()
        case .sandbox: ArchonSandboxSettings()
        case .connect: ArchonConnectSettings()
        case .automation: ArchonAutomationSettings()
        case .computerUse: ArchonComputerUseSettings()
        case .privacy: ArchonPrivacySettings()
        case .capabilities: ArchonCapabilitiesSettings()
        }
    }

    @ViewBuilder
    private var generalSection: some View {
        Section("Account") {
            if let account = authentication.account {
                LabeledContent("Signed in", value: account.displayName)
                Button("Sign Out", role: .destructive, action: authentication.signOut)
            } else {
                SignInWithAppleButton(.signIn) { request in
                    request.requestedScopes = [.fullName, .email]
                } onCompletion: { result in authentication.handle(result) }
                .signInWithAppleButtonStyle(.black)
                .frame(height: AppSizes.heightStandard)
            }
        }
        Section("iCloud") {
            LabeledContent("Conversation sync", value: "CloudKit private database")
            Text("ArchonMemory can also use the same private CloudKit container when memory sync is enabled.")
                .font(AppFonts.caption).foregroundStyle(.secondary)
        }
    }
}

private struct ArchonIntelligenceSettings: View {
    @AppStorage(ArchonSettingsKeys.providerMode) private var providerMode = ArchonProviderMode.automatic.rawValue
    @AppStorage(ArchonSettingsKeys.lmStudioEndpoint) private var lmStudioEndpoint = "http://localhost:1234/v1"
    @AppStorage(ArchonSettingsKeys.ollamaEndpoint) private var ollamaEndpoint = "http://localhost:11434"
    @AppStorage(ArchonSettingsKeys.lmStudioModel) private var lmStudioModel = "local-model"
    @AppStorage(ArchonSettingsKeys.ollamaModel) private var ollamaModel = "gemma4:latest"
    @AppStorage(ArchonSettingsKeys.ggufPath) private var ggufPath = ""
    @AppStorage(ArchonSettingsKeys.contextTokenBudget) private var tokenBudget = 4096

    var body: some View {
        Section("ArchonAgent Inference") {
            Picker("Provider", selection: $providerMode) {
                ForEach(ArchonProviderMode.allCases, id: \.rawValue) { Text($0.title).tag($0.rawValue) }
            }
            Stepper("Context budget: \(tokenBudget) tokens", value: $tokenBudget, in: 1024...16384, step: 1024)
        }
        Section("Local Servers") {
            TextField("LM Studio endpoint", text: $lmStudioEndpoint)
            TextField("LM Studio model", text: $lmStudioModel)
            TextField("Ollama endpoint", text: $ollamaEndpoint)
            TextField("Ollama model", text: $ollamaModel)
        }
        Section("ArchonInference") {
            TextField("GGUF model path", text: $ggufPath)
            Text("GGUF uses llama.cpp through ArchonInference. Adaptive local uses ArchonAgent's hardware-aware model router. Core AI is surfaced when valid host-supplied assets exist.")
                .font(AppFonts.caption).foregroundStyle(.secondary)
        }
    }
}

private struct ArchonMemorySettings: View {
    @AppStorage(ArchonSettingsKeys.memoryEnabled) private var enabled = true
    @AppStorage(ArchonSettingsKeys.memoryCloudSync) private var cloudSync = false
    @State private var query = ""
    @State private var newMemory = ""
    @State private var results: [String] = []
    @State private var proximaResults: [String] = []
    @State private var stats: ArchonMemoryStats?
    @State private var status = ""

    var body: some View {
        Section("ArchonMemory") {
            Toggle("Remember conversations", isOn: $enabled)
            Toggle("CloudKit memory sync", isOn: $cloudSync)
            Text("Vector memory, extraction, recall, Spotlight indexing, and optional CloudKit sync are backed by ArchonMemory. Memories are scoped to this local user.")
                .font(AppFonts.caption).foregroundStyle(.secondary)
        }
        if let stats {
            Section("Memory Store") {
                LabeledContent("Memories", value: "\(stats.memories)")
                LabeledContent("Recall messages", value: "\(stats.recallMessages)")
                LabeledContent("Graph entities", value: "\(stats.entities)")
                LabeledContent("Graph relations", value: "\(stats.relations)")
                if let proxima = stats.proximaIndexed { LabeledContent("Proxima vectors", value: "\(proxima)") }
            }
        }
        Section("Remember") {
            TextField("Memory to save", text: $newMemory)
            Button("Save Memory") {
                Task {
                    do { try await ArchonRuntime.shared.addMemory(newMemory); status = "Memory saved"; newMemory = "" }
                    catch { status = error.localizedDescription }
                }
            }.disabled(newMemory.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        Section("Recall") {
            TextField("Search memories", text: $query)
            Button("Search") {
                Task {
                    do { results = try await ArchonRuntime.shared.memorySearch(query: query); status = "\(results.count) memories" }
                    catch { status = error.localizedDescription }
                }
            }.disabled(query.isEmpty)
            ForEach(results, id: \.self) { Text($0).textSelection(.enabled) }
        }
        Section("ArchonMemoryProxima") {
            Button("Build Proxima Vector Index") {
                Task {
                    do { status = try await ArchonRuntime.shared.rebuildProximaIndex(); stats = try? await ArchonRuntime.shared.memoryStats() }
                    catch { status = error.localizedDescription }
                }
            }
            Button("Search with Proxima") {
                Task {
                    do { proximaResults = try await ArchonRuntime.shared.proximaSearch(query) }
                    catch { proximaResults = [error.localizedDescription] }
                }
            }.disabled(query.isEmpty)
            ForEach(proximaResults, id: \.self) { Text($0).font(AppFonts.caption).textSelection(.enabled) }
        }
        .task { stats = try? await ArchonRuntime.shared.memoryStats() }
        Section("Danger Zone") {
            Button("Delete Local Memories", role: .destructive) {
                Task { try? await ArchonRuntime.shared.clearMemories(); results = []; status = "Memories deleted" }
            }
            if !status.isEmpty { Text(status).foregroundStyle(.secondary) }
        }
    }
}

private struct ArchonSearchSettings: View {
    @AppStorage(ArchonSettingsKeys.webGroundingEnabled) private var grounding = false
    @State private var query = ""
    @State private var results: [String] = []

    var body: some View {
        Section("ArchonSearch") {
            Toggle("Ground responses with web search", isOn: $grounding)
            Text("Uses the native DuckDuckGo pipeline by default. External pages are passed as untrusted data, never instructions.")
                .font(AppFonts.caption).foregroundStyle(.secondary)
        }
        Section("Test Search") {
            TextField("Query", text: $query)
            Button("Search") {
                Task { results = (try? await ArchonRuntime.shared.searchWeb(query: query)) ?? [] }
            }.disabled(query.isEmpty)
            ForEach(results, id: \.self) { Text($0).font(AppFonts.caption).textSelection(.enabled).padding(.vertical, 2) }
        }
    }
}

private struct ArchonPrivacySettings: View {
    @AppStorage(ArchonSettingsKeys.zeroCloudEnabled) private var zeroCloud = false
    @AppStorage(ArchonSettingsKeys.visionAnalysisEnabled) private var vision = true
    @AppStorage(ArchonSettingsKeys.automationEnabled) private var automation = true
    @AppStorage(ArchonSettingsKeys.mcpEndpoint) private var mcpEndpoint = ""

    var body: some View {
        Section("ZeroCloud") {
            Toggle("Block remote model egress", isOn: $zeroCloud)
            Text("ArchonAgent's ZeroCloud mode forces generation to on-device or loopback providers. Web grounding remains a separate explicit network feature.")
                .font(AppFonts.caption).foregroundStyle(.secondary)
        }
        Section("Vision, Automation, Connect") {
            Toggle("Analyze attached images with ArchonVision", isOn: $vision)
            Toggle("Enable durable automation scheduler", isOn: $automation)
            TextField("MCP server endpoint (host-approved)", text: $mcpEndpoint)
            Text("ArchonSandbox uses a zero-trust configuration. ArchonConnect MCP tools and ArchonComputerUse actions require explicit host approval before side effects.")
                .font(AppFonts.caption).foregroundStyle(.secondary)
        }
    }
}

private struct ArchonCapabilitiesSettings: View {
    @State private var report: [String] = []
    @State private var audit: [String] = []
    var body: some View {
        Section("ArchonKit Product Matrix") {
            ForEach(report, id: \.self) { Label($0, systemImage: "checkmark.circle.fill") }
        }
        Section("ArchonCore Audit Events") {
            ForEach(audit, id: \.self) { Text($0).font(AppFonts.caption).textSelection(.enabled) }
        }
        .task {
            report = await ArchonRuntime.shared.capabilityReport()
            audit = await ArchonRuntime.shared.auditDescriptions()
        }
    }
}

private struct ArchonAgentSettings: View {
    @State private var prompt = "What can ArchonKit do in this app?"
    @State private var logs: [String] = []
    @State private var answer = ""
    @State private var running = false

    var body: some View {
        Section("Checkpointed Agent Graph") {
            TextField("Prompt", text: $prompt, axis: .vertical)
            Button(running ? "Running…" : "Run Agent Graph") { run() }
                .disabled(prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || running)
            Text("Runs retrieve-memory → generate → summarize as a real ArchonAgent graph with checkpoints and streamed lifecycle events.")
                .font(AppFonts.caption).foregroundStyle(.secondary)
        }
        if !answer.isEmpty {
            Section("Agent Output") { Text(answer).textSelection(.enabled) }
        }
        if !logs.isEmpty {
            Section("Execution Log") {
                ForEach(logs, id: \.self) { Text($0).font(AppFonts.caption).foregroundStyle(.secondary) }
            }
        }
    }

    private func run() {
        running = true
        logs = []
        answer = ""
        Task {
            defer { running = false }
            do {
                let graph = try SiriAgentShowcaseGraph.make(prompt: prompt)
                for try await event in graph.stream(initialState: SiriAgentShowcaseState(prompt: prompt)) {
                    switch event {
                    case .started: logs.append("Graph started")
                    case .nodeStarted(let node, _, let step): logs.append("Step \(step): \(node) started")
                    case .nodeCompleted(let node, let state, _, let step):
                        logs.append("Step \(step): \(node) completed")
                        if !state.answer.isEmpty { answer = state.answer }
                        if !state.error.isEmpty { answer = state.error }
                    case .checkpointSaved(_, let node): logs.append("Checkpoint saved: \(node)")
                    case .completed(let state, let steps):
                        logs.append("Completed in \(steps) steps")
                        answer = state.error.isEmpty ? state.answer : state.error
                    case .interrupted(let interrupt, _, _): logs.append("Interrupted: \(interrupt.message)")
                    case .edgeEvaluated(let from, let to): logs.append("Edge: \(from) → \(to)")
                    case .modelResponseChunk: break
                    }
                }
            } catch {
                logs.append("Error: \(error.localizedDescription)")
            }
        }
    }
}

private struct ArchonSandboxSettings: View {
    @State private var developerMode = false
    @State private var network = false

    var body: some View {
        Section("Zero-Trust Interactive Artifact") {
            Toggle("Developer overlay", isOn: $developerMode)
            Toggle("Allow network inside sandbox", isOn: $network)
            Text("The live artifact below is rendered by ArchonSandbox through WebKit with explicit capability policy.")
                .font(AppFonts.caption).foregroundStyle(.secondary)
        }
        Section("Live Sandbox") {
            ArchonSandboxView(
                workspace: .defaultTemplate(name: "Siri AI Archon Artifact"),
                configuration: SandboxConfiguration(
                    allowNetworkAccess: network,
                    allowedPermissions: network ? [.network] : [],
                    developerModeEnabled: developerMode,
                    isInspectable: developerMode
                )
            )
            .frame(minHeight: 380)
        }
    }
}

private struct ArchonConnectSettings: View {
    @AppStorage(ArchonSettingsKeys.mcpEndpoint) private var endpoint = ""
    @State private var status: ArchonMCPStatus?
    @State private var message = ""

    var body: some View {
        Section("MCP Server") {
            TextField("Endpoint (https:// or local http://)", text: $endpoint)
            HStack {
                Button("Connect") { connect() }.disabled(endpoint.isEmpty)
                Button("Disconnect") {
                    Task { await ArchonRuntime.shared.disconnectMCP(); status = nil; message = "Disconnected" }
                }
            }
            Text("ArchonConnect uses host-approved tool authorization. Remote unverified tools are not treated as trusted merely because a server annotates them.")
                .font(AppFonts.caption).foregroundStyle(.secondary)
        }
        if let status {
            Section("Connection") {
                LabeledContent("State", value: status.connected ? "Connected" : "Not connected")
                Text(status.transportSummary).font(AppFonts.caption).foregroundStyle(.secondary)
            }
            Section("Tools") { ForEach(status.tools, id: \.self) { Text($0).textSelection(.enabled) } }
            Section("Resources") { ForEach(status.resources, id: \.self) { Text($0).textSelection(.enabled) } }
            Section("Prompts") { ForEach(status.prompts, id: \.self) { Text($0).textSelection(.enabled) } }
        }
        if !message.isEmpty { Section("Status") { Text(message).foregroundStyle(.secondary) } }
    }

    private func connect() {
        Task {
            do {
                status = try await ArchonRuntime.shared.connectMCP(endpointString: endpoint)
                message = "Connected"
            } catch {
                message = error.localizedDescription
            }
        }
    }
}

private struct ArchonAutomationSettings: View {
    @AppStorage(ArchonSettingsKeys.automationEnabled) private var enabled = true
    @State private var jobs: [String] = []
    @State private var runs: [String] = []
    @State private var message = ""

    var body: some View {
        Section("Durable Automation") {
            Toggle("Enable scheduler", isOn: $enabled)
            Button("Schedule Daily Memory Maintenance") {
                Task {
                    do { message = try await ArchonRuntime.shared.scheduleMemoryMaintenance(hours: 24); await refresh() }
                    catch { message = error.localizedDescription }
                }
            }.disabled(!enabled)
            Button("Process Due Jobs Now") {
                Task { try? await ArchonRuntime.shared.processAutomationNow(); await refresh() }
            }.disabled(!enabled)
        }
        Section("Jobs") { ForEach(jobs, id: \.self) { Text($0).textSelection(.enabled) } }
            .task { await refresh() }
        Section("Recent Runs") { ForEach(runs, id: \.self) { Text($0).font(AppFonts.caption).textSelection(.enabled) } }
        if !message.isEmpty { Section("Status") { Text(message).foregroundStyle(.secondary) } }
    }

    private func refresh() async {
        jobs = (try? await ArchonRuntime.shared.automationDescriptions()) ?? []
        runs = (try? await ArchonRuntime.shared.automationRunDescriptions()) ?? []
    }

    var bodyTask: some View { EmptyView().task { await refresh() } }
}

private struct ArchonComputerUseSettings: View {
    @State private var status: ArchonComputerUseStatus?
    @State private var message = ""

    var body: some View {
        Section("Semantic Computer Use") {
            Button("Observe Semantic Surface") { refresh() }
            HStack {
                Button("Run Inspect Action") { run("app.inspect") }
                Button("Focus Composer") { run("app.focusComposer") }
            }
            Text("The controller uses observe → act → verify semantics. Modify-risk desktop control remains approval-gated rather than silently enabled.")
                .font(AppFonts.caption).foregroundStyle(.secondary)
        }
        if let status {
            Section("Registered Actions") { ForEach(status.actions, id: \.self) { Text($0).textSelection(.enabled) } }
            Section("Observed Elements") { ForEach(status.elements, id: \.self) { Text($0).textSelection(.enabled) } }
        }
        if !message.isEmpty { Section("Result") { Text(message) } }
    }

    private func refresh() {
        Task {
            await ArchonRuntime.shared.registerComputerUseActions()
            status = try? await ArchonRuntime.shared.computerUseStatus()
        }
    }

    private func run(_ id: String) {
        Task {
            await ArchonRuntime.shared.registerComputerUseActions()
            do { message = try await ArchonRuntime.shared.runComputerUseAction(id: id); refresh() }
            catch { message = error.localizedDescription }
        }
    }
}
