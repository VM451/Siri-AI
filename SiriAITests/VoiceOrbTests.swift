import Foundation
import Testing
@testable import SiriAI

@MainActor
private final class FakeVoiceInputService: VoiceInputControlling {
    var captureStartedCount = 0
    var captureStoppedCount = 0
    var stopSpeakingCount = 0
    var spokenMessages: [(text: String, muted: Bool)] = []

    func startCapture(
        onSpectrum: @escaping @MainActor @Sendable (VoiceAudioSpectrum) -> Void,
        onTranscript: @escaping @MainActor @Sendable (String, Bool) -> Void,
        onError: @escaping @MainActor @Sendable (String) -> Void
    ) async {
        captureStartedCount += 1
    }

    func stopCapture() {
        captureStoppedCount += 1
    }

    func speak(_ text: String, muted: Bool) {
        spokenMessages.append((text, muted))
    }

    func stopSpeaking() {
        stopSpeakingCount += 1
    }
}

@MainActor
struct VoiceOrbTests {
    @Test func entryMorphOvershootsHorizontallyAndSettlesToOrbSize() {
        let pillWidth: CGFloat = 540
        let start = VoiceOrbAnimator.evaluate(phase: .entering, elapsed: 0, pillWidth: pillWidth, spectrum: .zero)
        #expect(start.shapeWidth == pillWidth)
        #expect(start.shapeHeight == AppSizes.composerHeight)
        #expect(start.pillMix == 1)

        let mid = VoiceOrbAnimator.evaluate(
            phase: .entering,
            elapsed: VoiceOrbAnimator.enterDuration * 0.46,
            pillWidth: pillWidth,
            spectrum: .zero
        )
        #expect(abs(mid.shapeWidth - AppSizes.voiceOrbMinMorphWidth) < 0.5)
        #expect(mid.shapeHeight > AppSizes.composerHeight)

        let settled = VoiceOrbAnimator.evaluate(
            phase: .entering,
            elapsed: VoiceOrbAnimator.enterDuration,
            pillWidth: pillWidth,
            spectrum: .zero
        )
        #expect(abs(settled.shapeWidth - AppSizes.voiceOrb) < 0.01)
        #expect(abs(settled.shapeHeight - AppSizes.voiceOrb) < 0.01)
        #expect(settled.pillMix == 0)
    }

    @Test func collapseAndBloomTransitionToProcessingRing() {
        let collapsed = VoiceOrbAnimator.evaluate(
            phase: .collapsingToDot,
            elapsed: VoiceOrbAnimator.collapseDuration,
            pillWidth: 500,
            spectrum: .zero
        )
        #expect(abs(collapsed.shapeWidth - AppSizes.voiceOrbProcessing) < 0.01)
        #expect(abs(collapsed.shapeHeight - AppSizes.voiceOrbProcessing) < 0.01)
        #expect(collapsed.dotMix == 1)
        #expect(collapsed.ringExpand == 0)

        let bloomingMid = VoiceOrbAnimator.evaluate(
            phase: .bloomingRing,
            elapsed: VoiceOrbAnimator.bloomDuration * 0.5,
            pillWidth: 500,
            spectrum: .zero
        )
        #expect(bloomingMid.ringExpand > 0.4 && bloomingMid.ringExpand < 0.6)

        let processing = VoiceOrbAnimator.evaluate(
            phase: .processing,
            elapsed: 1.0,
            pillWidth: 500,
            spectrum: .zero
        )
        #expect(processing.shapeWidth == AppSizes.voiceOrbProcessing)
        #expect(processing.dotMix == 1)
        #expect(processing.ringExpand == 1)
    }

    @Test func audioAnalyzerDistinguishesSilenceLowAndHighFrequencies() {
        let silent = [Float](repeating: 0, count: 1024)
        let silentSpectrum = silent.withUnsafeBufferPointer {
            VoiceAudioAnalyzer.analyze(samples: $0, sampleRate: 48_000)
        }
        #expect(silentSpectrum == .zero)

        let sampleRate = 48_000.0
        let lowWave = (0..<1024).map { i in
            Float(0.22 * sin(2.0 * .pi * 180.0 * Double(i) / sampleRate))
        }
        let lowSpectrum = lowWave.withUnsafeBufferPointer {
            VoiceAudioAnalyzer.analyze(samples: $0, sampleRate: sampleRate)
        }
        #expect(lowSpectrum.level > 0.4)
        #expect(lowSpectrum.lowBand > lowSpectrum.highBand)

        let highWave = (0..<1024).map { i in
            Float(0.22 * sin(2.0 * .pi * 4200.0 * Double(i) / sampleRate))
        }
        let highSpectrum = highWave.withUnsafeBufferPointer {
            VoiceAudioAnalyzer.analyze(samples: $0, sampleRate: sampleRate)
        }
        #expect(highSpectrum.level > 0.4)
        #expect(highSpectrum.highBand > lowSpectrum.highBand)
    }

    @Test func finalTranscriptSubmitsOnceAndTransitionsToProcessing() {
        let fakeService = FakeVoiceInputService()
        let viewModel = VoiceSessionViewModel(voiceService: fakeService, silenceCommitDelay: 10)
        var submitted: [String] = []

        viewModel.enterVoiceMode { text in
            submitted.append(text)
        }
        #expect(viewModel.phase == .entering)
        #expect(viewModel.isOutputMuted == true)

        viewModel.phase = .listening
        viewModel.ingestSpectrum(VoiceAudioSpectrum(level: 0.8, lowBand: 0.7, midBand: 0.6, highBand: 0.5))
        #expect(viewModel.smoothedSpectrum.level > 0.3)

        viewModel.ingestTranscript("Hey Siri do you hear me loud and clear", isFinal: true)
        viewModel.ingestTranscript("Duplicate final", isFinal: true)

        #expect(submitted == ["Hey Siri do you hear me loud and clear"])
        #expect(viewModel.phase == .collapsingToDot)
        #expect(viewModel.smoothedSpectrum == .zero)

        viewModel.toggleMute()
        #expect(viewModel.isOutputMuted == false)
        viewModel.handleResponseCompleted(assistantText: "Loud and clear.")
        #expect(fakeService.spokenMessages.count == 1)
        #expect(fakeService.spokenMessages.first?.muted == false)
        #expect(viewModel.phase == .returningToListening)

        viewModel.toggleMute()
        #expect(viewModel.isOutputMuted == true)
        #expect(fakeService.stopSpeakingCount >= 1)
    }
}
