import Foundation

@MainActor
@Observable
final class VoiceSessionViewModel {
    var phase: VoiceOrbPhase = .hidden
    var phaseStartDate = Date()
    var sessionStartDate = Date()
    var isOutputMuted = true
    var liveTranscript = ""
    var smoothedSpectrum: VoiceAudioSpectrum = .zero

    var isVisible: Bool {
        phase != .hidden
    }

    private let voiceService: any VoiceInputControlling
    private let silenceCommitDelay: TimeInterval
    private var transitionTask: Task<Void, Never>?
    private var silenceCommitTask: Task<Void, Never>?
    private var hasSubmittedCurrentUtterance = false
    private var onSubmitUtterance: ((String) -> Void)?

    init(
        voiceService: (any VoiceInputControlling)? = nil,
        silenceCommitDelay: TimeInterval = 1.35
    ) {
        self.voiceService = voiceService ?? LiveVoiceInputService()
        self.silenceCommitDelay = silenceCommitDelay
    }

    func enterVoiceMode(onSubmit: @escaping (String) -> Void) {
        onSubmitUtterance = onSubmit
        transitionTask?.cancel()
        silenceCommitTask?.cancel()
        hasSubmittedCurrentUtterance = false
        liveTranscript = ""
        smoothedSpectrum = .zero

        let now = Date()
        sessionStartDate = now
        setPhase(.entering, at: now)

        transitionTask = Task { @MainActor [weak self] in
            guard let self else { return }
            try? await Task.sleep(for: .milliseconds(Int(VoiceOrbAnimator.enterDuration * 1000)))
            guard !Task.isCancelled, self.phase == .entering else { return }
            self.setPhase(.listening, at: Date())
            await self.beginListeningCapture()
        }
    }

    func exitVoiceMode() {
        transitionTask?.cancel()
        silenceCommitTask?.cancel()
        voiceService.stopCapture()
        voiceService.stopSpeaking()
        smoothedSpectrum = .zero
        liveTranscript = ""
        hasSubmittedCurrentUtterance = false

        guard phase != .hidden else { return }
        setPhase(.exiting, at: Date())
        transitionTask = Task { @MainActor [weak self] in
            guard let self else { return }
            try? await Task.sleep(for: .milliseconds(Int(VoiceOrbAnimator.exitDuration * 1000)))
            guard !Task.isCancelled, self.phase == .exiting else { return }
            self.setPhase(.hidden, at: Date())
        }
    }

    func toggleMute() {
        isOutputMuted.toggle()
        if isOutputMuted {
            voiceService.stopSpeaking()
        }
    }

    func handleOrbTap() {
        guard phase == .listening else { return }
        let trimmed = liveTranscript.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            commitCurrentUtterance()
        }
    }

    func ingestSpectrum(_ incoming: VoiceAudioSpectrum) {
        guard phase == .listening || phase == .entering else {
            smoothedSpectrum = .zero
            return
        }
        smoothedSpectrum = smoothedSpectrum.interpolated(toward: incoming, attack: 0.44, release: 0.14)
        if incoming.level > 0.14, !liveTranscript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            scheduleSilenceCommit()
        }
    }

    func ingestTranscript(_ transcript: String, isFinal: Bool) {
        guard phase == .listening, !hasSubmittedCurrentUtterance else { return }
        let trimmed = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        liveTranscript = trimmed
        if isFinal {
            commitCurrentUtterance()
        } else {
            scheduleSilenceCommit()
        }
    }

    func transitionToProcessing() {
        transitionTask?.cancel()
        silenceCommitTask?.cancel()
        voiceService.stopCapture()
        smoothedSpectrum = .zero

        setPhase(.collapsingToDot, at: Date())
        transitionTask = Task { @MainActor [weak self] in
            guard let self else { return }
            try? await Task.sleep(for: .milliseconds(Int(VoiceOrbAnimator.collapseDuration * 1000)))
            guard !Task.isCancelled, self.phase == .collapsingToDot else { return }
            self.setPhase(.bloomingRing, at: Date())
            try? await Task.sleep(for: .milliseconds(Int(VoiceOrbAnimator.bloomDuration * 1000)))
            guard !Task.isCancelled, self.phase == .bloomingRing else { return }
            self.setPhase(.processing, at: Date())
        }
    }

    func handleResponseCompleted(assistantText: String?) {
        guard isVisible, phase != .exiting else { return }
        if let assistantText {
            voiceService.speak(assistantText, muted: isOutputMuted)
        }
        guard phase == .collapsingToDot || phase == .bloomingRing || phase == .processing else { return }

        transitionTask?.cancel()
        setPhase(.returningToListening, at: Date())
        transitionTask = Task { @MainActor [weak self] in
            guard let self else { return }
            try? await Task.sleep(for: .milliseconds(Int(VoiceOrbAnimator.returnDuration * 1000)))
            guard !Task.isCancelled, self.phase == .returningToListening else { return }
            self.hasSubmittedCurrentUtterance = false
            self.liveTranscript = ""
            self.setPhase(.listening, at: Date())
            await self.beginListeningCapture()
        }
    }

    private func beginListeningCapture() async {
        await voiceService.startCapture(
            onSpectrum: { [weak self] spectrum in
                self?.ingestSpectrum(spectrum)
            },
            onTranscript: { [weak self] text, isFinal in
                self?.ingestTranscript(text, isFinal: isFinal)
            },
            onError: { [weak self] _ in
                self?.smoothedSpectrum = .zero
            }
        )
    }

    private func scheduleSilenceCommit() {
        silenceCommitTask?.cancel()
        let delayMS = max(1, Int(silenceCommitDelay * 1000))
        silenceCommitTask = Task { @MainActor [weak self] in
            guard let self else { return }
            try? await Task.sleep(for: .milliseconds(delayMS))
            guard !Task.isCancelled else { return }
            self.commitCurrentUtterance()
        }
    }

    private func commitCurrentUtterance() {
        guard !hasSubmittedCurrentUtterance else { return }
        let utterance = liveTranscript.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !utterance.isEmpty else { return }
        hasSubmittedCurrentUtterance = true
        liveTranscript = ""
        transitionToProcessing()
        onSubmitUtterance?(utterance)
    }

    private func setPhase(_ next: VoiceOrbPhase, at date: Date) {
        phase = next
        phaseStartDate = date
    }

}
