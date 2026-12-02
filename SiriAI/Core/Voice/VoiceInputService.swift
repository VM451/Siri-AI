import AVFoundation
import Foundation
import OSLog
import Speech

@MainActor
protocol VoiceInputControlling: AnyObject {
    func startCapture(
        onSpectrum: @escaping @MainActor @Sendable (VoiceAudioSpectrum) -> Void,
        onTranscript: @escaping @MainActor @Sendable (String, Bool) -> Void,
        onError: @escaping @MainActor @Sendable (String) -> Void
    ) async
    func stopCapture()
    func speak(_ text: String, muted: Bool)
    func stopSpeaking()
}

@MainActor
final class LiveVoiceInputService: VoiceInputControlling {
    private static let logger = Logger(subsystem: "com.nitiphoom.siriai.mac", category: "Voice")

    private var audioEngine: AVAudioEngine?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let speechSynthesizer = AVSpeechSynthesizer()

    func startCapture(
        onSpectrum: @escaping @MainActor @Sendable (VoiceAudioSpectrum) -> Void,
        onTranscript: @escaping @MainActor @Sendable (String, Bool) -> Void,
        onError: @escaping @MainActor @Sendable (String) -> Void
    ) async {
        stopCapture()
        stopSpeaking()

        let micAllowed = await Self.requestMicrophoneAccess()
        guard micAllowed else {
            Self.logger.notice("Microphone access not granted; keeping orb in visual-only listening mode.")
            return
        }

        let speechAllowed = await Self.requestSpeechAuthorization()

        let engine = AVAudioEngine()
        let inputNode = engine.inputNode
        let format = inputNode.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else {
            onError("No active microphone input device is available.")
            return
        }

        let hasRecognizer: Bool
        if speechAllowed, let recognizer = SFSpeechRecognizer(), recognizer.isAvailable {
            let req = SFSpeechAudioBufferRecognitionRequest()
            req.shouldReportPartialResults = true
            req.addsPunctuation = true
            recognitionRequest = req
            recognitionTask = recognizer.recognitionTask(
                with: req,
                resultHandler: Self.makeRecognitionHandler(onTranscript: onTranscript)
            )
            hasRecognizer = true
        } else {
            hasRecognizer = false
        }

        inputNode.removeTap(onBus: 0)
        do {
            try inputNode.installAudioTap(
                onBus: 0,
                bufferSize: 1024,
                format: format,
                tapProvider: Self.makeAudioTap(
                    forwardsBuffers: hasRecognizer,
                    onAudioChunk: { [weak self] copiedBuffer, spectrum in
                        if let copiedBuffer {
                            self?.recognitionRequest?.append(copiedBuffer)
                        }
                        onSpectrum(spectrum)
                    }
                )
            )
            engine.prepare()
            try engine.start()
            audioEngine = engine
        } catch {
            inputNode.removeTap(onBus: 0)
            recognitionRequest?.endAudio()
            recognitionTask?.cancel()
            recognitionRequest = nil
            recognitionTask = nil
            Self.logger.error("Failed to start AVAudioEngine: \(error.localizedDescription, privacy: .public)")
            onError("Microphone capture could not start.")
        }
    }

    func stopCapture() {
        if let audioEngine {
            audioEngine.inputNode.removeTap(onBus: 0)
            audioEngine.stop()
        }
        audioEngine = nil
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        recognitionTask?.cancel()
        recognitionTask = nil
    }

    func speak(_ text: String, muted: Bool) {
        guard !muted else {
            stopSpeaking()
            return
        }
        let cleaned = ConversationListViewModel.markdownPlainText(text)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return }
        stopSpeaking()
        let utterance = AVSpeechUtterance(string: String(cleaned.prefix(420)))
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate
        speechSynthesizer.speak(utterance)
    }

    func stopSpeaking() {
        if speechSynthesizer.isSpeaking {
            speechSynthesizer.stopSpeaking(at: .immediate)
        }
    }

    private static func requestMicrophoneAccess() async -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized:
            return true
        case .notDetermined:
            return await AVCaptureDevice.requestAccess(for: .audio)
        case .denied, .restricted:
            return false
        @unknown default:
            return false
        }
    }

    private static func requestSpeechAuthorization() async -> Bool {
        switch SFSpeechRecognizer.authorizationStatus() {
        case .authorized:
            return true
        case .notDetermined:
            return await withCheckedContinuation { continuation in
                SFSpeechRecognizer.requestAuthorization { status in
                    continuation.resume(returning: status == .authorized)
                }
            }
        case .denied, .restricted:
            return false
        @unknown default:
            return false
        }
    }

    nonisolated private static func makeAudioTap(
        forwardsBuffers: Bool,
        onAudioChunk: @escaping @MainActor @Sendable (AVAudioPCMBuffer?, VoiceAudioSpectrum) -> Void
    ) -> @Sendable (AVReadOnlyAudioPCMBuffer, AVAudioTime) -> Void {
        return { readOnlyBuffer, _ in
            let pcmBuffer = AVAudioPCMBuffer(copying: readOnlyBuffer)
            let frameLength = Int(pcmBuffer.frameLength)
            guard frameLength > 0, let channelData = pcmBuffer.floatChannelData else { return }
            let ptr = UnsafeBufferPointer(start: channelData[0], count: frameLength)
            let spectrum = VoiceAudioAnalyzer.analyze(samples: ptr, sampleRate: pcmBuffer.format.sampleRate)
            let forwarded = forwardsBuffers ? pcmBuffer : nil
            Task { @MainActor in
                onAudioChunk(forwarded, spectrum)
            }
        }
    }

    nonisolated private static func makeRecognitionHandler(
        onTranscript: @escaping @MainActor @Sendable (String, Bool) -> Void
    ) -> (SFSpeechRecognitionResult?, (any Error)?) -> Void {
        return { result, _ in
            guard let result else { return }
            let transcript = result.bestTranscription.formattedString
            let isFinal = result.isFinal
            Task { @MainActor in
                onTranscript(transcript, isFinal)
            }
        }
    }
}
