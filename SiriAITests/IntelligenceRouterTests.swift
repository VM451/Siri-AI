import Testing
@testable import SiriAI

struct IntelligenceRouterTests {
    @Test func ordinaryPromptPrefersOnDevice() {
        #expect(IntelligenceRouter.choose(prompt: "Hello", hasAttachments: false, onDeviceAvailable: true, cloudAvailable: true) == .onDevice)
    }

    @Test func attachmentPromptUsesCloudWhenAvailable() {
        #expect(IntelligenceRouter.choose(prompt: "Read this", hasAttachments: true, onDeviceAvailable: true, cloudAvailable: true) == .privateCloud)
    }

    @Test func longPromptUsesCloudWhenAvailable() {
        let prompt = String(repeating: "a", count: IntelligenceRouter.cloudCharacterThreshold + 1)
        #expect(IntelligenceRouter.choose(prompt: prompt, hasAttachments: false, onDeviceAvailable: true, cloudAvailable: true) == .privateCloud)
    }

    @Test func complexReasoningPromptUsesCloudWhenAvailable() {
        #expect(IntelligenceRouter.choose(prompt: "Compare these two architectural approaches", hasAttachments: false, onDeviceAvailable: true, cloudAvailable: true) == .privateCloud)
    }

    @Test func ordinaryPromptFallsBackToCloudWithoutOnDeviceModel() {
        #expect(IntelligenceRouter.choose(prompt: "Hello", hasAttachments: false, onDeviceAvailable: false, cloudAvailable: true) == .privateCloud)
    }

    @Test func cloudPreferredPromptFallsBackToOnDeviceWithoutCloud() {
        #expect(IntelligenceRouter.choose(prompt: "Read this", hasAttachments: true, onDeviceAvailable: true, cloudAvailable: false) == .onDevice)
    }

    @Test func noAvailableModelIsUnavailable() {
        #expect(IntelligenceRouter.choose(prompt: "Hello", hasAttachments: false, onDeviceAvailable: false, cloudAvailable: false) == .unavailable)
    }
}
