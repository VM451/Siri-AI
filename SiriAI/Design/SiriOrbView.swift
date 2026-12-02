import SwiftUI

struct SiriOrbView: View {
    var voiceSession: VoiceSessionViewModel?
    @State private var standaloneStartDate = Date()

    var body: some View {
        if let voiceSession {
            interactiveOrb(voiceSession: voiceSession)
        } else {
            standaloneOrb
        }
    }

    private func interactiveOrb(voiceSession: VoiceSessionViewModel) -> some View {
        GeometryReader { proxy in
            let canvasWidth = max(proxy.size.width, AppSizes.voiceOrb)
            TimelineView(.animation) { timeline in
                let now = timeline.date
                let phaseElapsed = max(0, now.timeIntervalSince(voiceSession.phaseStartDate))
                let totalElapsed = max(0, now.timeIntervalSince(voiceSession.sessionStartDate))
                let spectrum = voiceSession.smoothedSpectrum
                let state = VoiceOrbAnimator.evaluate(
                    phase: voiceSession.phase,
                    elapsed: phaseElapsed,
                    pillWidth: canvasWidth,
                    spectrum: spectrum
                )
                Color.clear
                    .overlay(alignment: .bottom) {
                        orbShaderSurface(
                            state: state,
                            totalElapsed: totalElapsed,
                            spectrum: spectrum
                        )
                        .padding(.bottom, AppSizes.voiceOrbBottomMargin)
                        .onTapGesture {
                            voiceSession.handleOrbTap()
                        }
                    }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: AppSizes.voiceOrbCanvasHeight)
        .padding(.bottom, -AppSizes.voiceOrbBottomMargin)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel(for: voiceSession.phase))
        .accessibilityAddTraits(.isButton)
    }

    private var standaloneOrb: some View {
        TimelineView(.animation) { timeline in
            let totalElapsed = max(0, timeline.date.timeIntervalSince(standaloneStartDate))
            let state = VoiceOrbAnimator.evaluate(
                phase: .listening,
                elapsed: totalElapsed,
                pillWidth: AppSizes.voiceOrb,
                spectrum: .zero
            )
            orbShaderSurface(
                state: state,
                totalElapsed: totalElapsed,
                spectrum: .zero
            )
        }
        .frame(width: AppSizes.voiceOrb, height: AppSizes.voiceOrb)
        .accessibilityLabel("Siri voice input")
    }

    private func orbShaderSurface(
        state: VoiceOrbRenderState,
        totalElapsed: TimeInterval,
        spectrum: VoiceAudioSpectrum
    ) -> some View {
        let diameter = max(state.shapeHeight, 1)
        let aspect = max(state.shapeWidth, 1) / diameter
        let midHigh = min(max(spectrum.midBand * 0.6 + spectrum.highBand * 0.4, 0), 1)
        return ZStack {
            Ellipse()
                .fill(Color.black.opacity(0.16))
                .frame(width: diameter * 0.62, height: max(5, diameter * 0.07))
                .blur(radius: diameter * 0.045)
                .offset(y: diameter * 0.48)
            Circle()
                .fill(Color.black)
                .colorEffect(
                    ShaderLibrary.siriOrb(
                        .float2(Float(diameter), Float(diameter)),
                        .float2(Float(diameter), Float(diameter)),
                        .float4(
                            Float(totalElapsed),
                            Float(spectrum.level),
                            Float(spectrum.lowBand),
                            Float(midHigh)
                        ),
                        .float4(
                            Float(state.pillMix),
                            Float(state.dotMix),
                            Float(state.ringExpand),
                            Float(state.dotScale)
                        )
                    )
                )
                .clipShape(Circle())
                .frame(width: diameter, height: diameter)
        }
        .frame(width: diameter, height: diameter)
        .scaleEffect(x: aspect, y: 1)
    }

    private func accessibilityLabel(for phase: VoiceOrbPhase) -> String {
        switch phase {
        case .collapsingToDot, .bloomingRing, .processing:
            "Siri is processing voice request"
        default:
            "Siri voice input"
        }
    }
}
