import CoreGraphics
import Foundation

enum VoiceOrbPhase: String, Equatable, Sendable {
    case hidden
    case entering
    case listening
    case collapsingToDot
    case bloomingRing
    case processing
    case returningToListening
    case exiting
}

struct VoiceAudioSpectrum: Equatable, Sendable {
    var level: Double
    var lowBand: Double
    var midBand: Double
    var highBand: Double

    static let zero = VoiceAudioSpectrum(level: 0, lowBand: 0, midBand: 0, highBand: 0)

    func interpolated(toward target: VoiceAudioSpectrum, attack: Double, release: Double) -> VoiceAudioSpectrum {
        func step(_ current: Double, _ next: Double) -> Double {
            let factor = next > current ? attack : release
            return current + (next - current) * factor
        }
        return VoiceAudioSpectrum(
            level: step(level, target.level),
            lowBand: step(lowBand, target.lowBand),
            midBand: step(midBand, target.midBand),
            highBand: step(highBand, target.highBand)
        )
    }
}

struct VoiceOrbRenderState: Equatable, Sendable {
    var shapeWidth: CGFloat
    var shapeHeight: CGFloat
    var pillMix: Double
    var dotMix: Double
    var ringExpand: Double
    var dotScale: Double
}

enum VoiceOrbAnimator {
    static let enterDuration: TimeInterval = 0.48
    static let collapseDuration: TimeInterval = 0.44
    static let bloomDuration: TimeInterval = 0.36
    static let returnDuration: TimeInterval = 0.36
    static let exitDuration: TimeInterval = 0.28

    static func evaluate(
        phase: VoiceOrbPhase,
        elapsed: TimeInterval,
        pillWidth: CGFloat,
        spectrum: VoiceAudioSpectrum
    ) -> VoiceOrbRenderState {
        let startWidth = max(pillWidth, AppSizes.voiceOrb * 2)
        let orbSize = AppSizes.voiceOrb
        let procSize = AppSizes.voiceOrbProcessing
        let minMorphWidth = AppSizes.voiceOrbMinMorphWidth
        let pillHeight = AppSizes.composerHeight

        switch phase {
        case .hidden:
            return VoiceOrbRenderState(
                shapeWidth: startWidth,
                shapeHeight: pillHeight,
                pillMix: 1,
                dotMix: 0,
                ringExpand: 0,
                dotScale: 1
            )

        case .entering:
            let u = clamp01(elapsed / enterDuration)
            let split = 0.46
            let width: CGFloat
            if u < split {
                let s = cosineEase(u / split)
                width = lerp(startWidth, minMorphWidth, s)
            } else {
                let s = cosineEase((u - split) / (1.0 - split))
                width = lerp(minMorphWidth, orbSize, s)
            }
            let heightEase = cosineEase(min(u / 0.62, 1.0))
            let height = lerp(pillHeight, orbSize, heightEase)
            let pillMix = 1.0 - cosineEase(min(u / 0.42, 1.0))
            return VoiceOrbRenderState(
                shapeWidth: width,
                shapeHeight: height,
                pillMix: pillMix,
                dotMix: 0,
                ringExpand: 0,
                dotScale: 1
            )

        case .listening:
            let bassLift = CGFloat(spectrum.lowBand) * AppSpacing.xxSmall
            let highSqueeze = CGFloat(spectrum.highBand) * AppSpacing.hairline
            return VoiceOrbRenderState(
                shapeWidth: orbSize + bassLift - highSqueeze,
                shapeHeight: orbSize + bassLift,
                pillMix: 0,
                dotMix: 0,
                ringExpand: 0,
                dotScale: 1
            )

        case .collapsingToDot:
            let u = clamp01(elapsed / collapseDuration)
            let shrinkProgress = clamp01(u / 0.64)
            let hEase = cosineEase(shrinkProgress)
            let height = lerp(orbSize, procSize, hEase)
            let ovalDip = sin(.pi * shrinkProgress) * AppSpacing.small
            let width = lerp(orbSize, procSize, hEase) - CGFloat(ovalDip)
            let dotMix = cosineEase(clamp01(u / 0.58))
            let dotScale = lerpDouble(1.75, 1.0, cosineEase(clamp01((u - 0.18) / 0.55)))
            return VoiceOrbRenderState(
                shapeWidth: width,
                shapeHeight: height,
                pillMix: 0,
                dotMix: dotMix,
                ringExpand: 0,
                dotScale: dotScale
            )

        case .bloomingRing:
            let u = clamp01(elapsed / bloomDuration)
            let expand = cosineEase(u)
            return VoiceOrbRenderState(
                shapeWidth: procSize,
                shapeHeight: procSize,
                pillMix: 0,
                dotMix: 1,
                ringExpand: expand,
                dotScale: 1
            )

        case .processing:
            return VoiceOrbRenderState(
                shapeWidth: procSize,
                shapeHeight: procSize,
                pillMix: 0,
                dotMix: 1,
                ringExpand: 1,
                dotScale: 1
            )

        case .returningToListening:
            let u = clamp01(elapsed / returnDuration)
            let ringExpand = 1.0 - cosineEase(clamp01(u / 0.55))
            let dotMix = 1.0 - cosineEase(clamp01((u - 0.35) / 0.65))
            let size = lerp(procSize, orbSize, cosineEase(u))
            return VoiceOrbRenderState(
                shapeWidth: size,
                shapeHeight: size,
                pillMix: 0,
                dotMix: dotMix,
                ringExpand: ringExpand,
                dotScale: 1
            )

        case .exiting:
            let u = clamp01(elapsed / exitDuration)
            let s = cosineEase(u)
            return VoiceOrbRenderState(
                shapeWidth: lerp(orbSize, startWidth, s),
                shapeHeight: lerp(orbSize, pillHeight, s),
                pillMix: s,
                dotMix: 0,
                ringExpand: 0,
                dotScale: 1
            )
        }
    }

    private static func clamp01(_ value: Double) -> Double {
        min(max(value, 0), 1)
    }

    private static func cosineEase(_ value: Double) -> Double {
        let clamped = clamp01(value)
        return 0.5 - 0.5 * cos(.pi * clamped)
    }

    private static func lerp(_ a: CGFloat, _ b: CGFloat, _ t: Double) -> CGFloat {
        a + (b - a) * CGFloat(t)
    }

    private static func lerpDouble(_ a: Double, _ b: Double, _ t: Double) -> Double {
        a + (b - a) * t
    }
}

enum VoiceAudioAnalyzer {
    nonisolated static func analyze(samples: UnsafeBufferPointer<Float>, sampleRate: Double) -> VoiceAudioSpectrum {
        guard !samples.isEmpty, sampleRate > 0 else { return .zero }

        let dt = 1.0 / sampleRate
        let rcLow = 1.0 / (2.0 * .pi * 340.0)
        let alphaLow = Float(dt / (rcLow + dt))
        let rcMid = 1.0 / (2.0 * .pi * 2100.0)
        let alphaMid = Float(dt / (rcMid + dt))

        var lpLow: Float = 0
        var lpMid: Float = 0
        var sumSqAll: Double = 0
        var sumSqLow: Double = 0
        var sumSqMid: Double = 0
        var sumSqHigh: Double = 0

        for sample in samples {
            lpLow += alphaLow * (sample - lpLow)
            lpMid += alphaMid * (sample - lpMid)
            let midComponent = lpMid - lpLow
            let highComponent = sample - lpMid

            sumSqAll += Double(sample * sample)
            sumSqLow += Double(lpLow * lpLow)
            sumSqMid += Double(midComponent * midComponent)
            sumSqHigh += Double(highComponent * highComponent)
        }

        let count = Double(samples.count)
        let level = normalizeDB(rms: sqrt(sumSqAll / count), floorDB: -47.0, ceilingDB: -11.0)
        guard level > 0.01 else { return .zero }

        let low = normalizeDB(rms: sqrt(sumSqLow / count), floorDB: -50.0, ceilingDB: -13.0)
        let mid = normalizeDB(rms: sqrt(sumSqMid / count), floorDB: -52.0, ceilingDB: -15.0)
        let high = normalizeDB(rms: sqrt(sumSqHigh / count), floorDB: -56.0, ceilingDB: -19.0)

        return VoiceAudioSpectrum(
            level: level,
            lowBand: min(max(low, level * 0.45), 1.0),
            midBand: min(max(mid, level * 0.35), 1.0),
            highBand: min(max(high, level * 0.25), 1.0)
        )
    }

    nonisolated private static func normalizeDB(rms: Double, floorDB: Double, ceilingDB: Double) -> Double {
        guard rms > 1e-7 else { return 0 }
        let db = 20.0 * log10(rms)
        let normalized = (db - floorDB) / (ceilingDB - floorDB)
        let clamped = min(max(normalized, 0), 1)
        return clamped * clamped * (3.0 - 2.0 * clamped)
    }
}
