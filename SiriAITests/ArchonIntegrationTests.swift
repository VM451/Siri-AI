import Foundation
import Testing
@testable import SiriAI

struct ArchonIntegrationTests {
    @Test func settingsSnapshotUsesSafeLocalDefaults() throws {
        let suite = "ArchonIntegrationTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        let snapshot = ArchonSettingsStore.snapshot(defaults: defaults)

        #expect(snapshot.providerMode == .automatic)
        #expect(snapshot.memoryEnabled)
        #expect(snapshot.visionAnalysisEnabled)
        #expect(snapshot.automationEnabled)
        #expect(snapshot.contextTokenBudget == 4096)
        #expect(!snapshot.memoryCloudSync)
        #expect(!snapshot.webGroundingEnabled)
        #expect(!snapshot.zeroCloudEnabled)
        #expect(snapshot.lmStudioEndpoint.hasPrefix("http://localhost:"))
        #expect(snapshot.ollamaEndpoint.hasPrefix("http://localhost:"))
    }

    @Test func providerModesExposeRealArchonRoutingChoices() {
        #expect(Set(ArchonProviderMode.allCases).contains(.automatic))
        #expect(Set(ArchonProviderMode.allCases).contains(.appleOnDevice))
        #expect(Set(ArchonProviderMode.allCases).contains(.privateCloud))
        #expect(Set(ArchonProviderMode.allCases).contains(.adaptiveLocal))
        #expect(Set(ArchonProviderMode.allCases).contains(.gguf))
        #expect(Set(ArchonProviderMode.allCases).contains(.lmStudio))
        #expect(Set(ArchonProviderMode.allCases).contains(.ollama))
    }

    @Test func agentShowcaseGraphCompilesWithCheckpointedNodes() throws {
        _ = try SiriAgentShowcaseGraph.make(prompt: "Test Archon graph")
    }

    @Test func semanticObservationProviderExposesRealComposerSurface() async throws {
        let snapshot = try await SiriSemanticObservationProvider().captureSnapshot()
        let ids = Set(snapshot.elements.map(\.id))

        #expect(snapshot.screenID == "siriai/main-window")
        #expect(ids.contains("composer.input"))
        #expect(ids.contains("composer.attach"))
        #expect(ids.contains("composer.voice"))
        #expect(ids.contains("sidebar.newConversation"))
    }

    @Test func integrationProbeUsesPinnedArchonKitRevision() {
        #expect(ArchonIntegrationProbe.packageRevision == "f8c9796467dc24cc2e32c3838342a32feef5ff94")
    }
}
