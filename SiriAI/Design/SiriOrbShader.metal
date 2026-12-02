#include <metal_stdlib>
using namespace metal;

namespace {
inline float orbSmoothstep(float e0, float e1, float x) {
    float t = clamp((x - e0) / max(e1 - e0, 1e-5f), 0.0f, 1.0f);
    return t * t * (3.0f - 2.0f * t);
}

inline float gaussian(float x) {
    return exp(-x * x);
}
}

[[ stitchable ]] half4 siriOrb(
    float2 position,
    half4 currentColor,
    float2 canvasSize,
    float2 shapeSize,
    float4 waveParams,
    float4 modeParams
) {
    // waveParams: x = time, y = audioLevel, z = lowBand, w = midHighMix
    // modeParams: x = pillMix, y = dotMix, z = ringExpand, w = dotScale
    float t = waveParams.x;
    float audio = clamp(waveParams.y, 0.0f, 1.0f);
    float low = clamp(waveParams.z, 0.0f, 1.0f);
    float mid = clamp(mix(audio, waveParams.w, 0.65f), 0.0f, 1.0f);
    float high = clamp(waveParams.w, 0.0f, 1.0f);
    float pillMix = clamp(modeParams.x, 0.0f, 1.0f);
    float dotMix = clamp(modeParams.y, 0.0f, 1.0f);
    float ringExpand = clamp(modeParams.z, 0.0f, 1.0f);
    float dotScale = max(modeParams.w, 0.2f);

    float2 uv = (position / max(shapeSize, float2(1.0f))) * 2.0f - 1.0f;
    float u = clamp(uv.x, -1.0f, 1.0f);
    float v = clamp(uv.y, -1.0f, 1.0f);
    float r2 = u * u + v * v;
    float z = sqrt(max(0.0f, 1.0f - r2));

    // A level-driven angular ripple refracts the environment instead of painting a flat lit ball.
    float envelope = max(1.0f - r2, 0.0f);
    float w1 = (0.018f + 0.105f * audio)
        * sin(t * 2.2f + u * 5.2f + v * 1.4f)
        * cos(t * 1.7f - u * 3.4f + v * 2.1f);
    float w2 = (0.012f + 0.065f * audio) * sin(t * 3.1f - u * 8.0f + v * 2.0f);
    float3 n = normalize(float3(
        u + (w1 + w2) * envelope,
        v + (w1 * 0.55f - w2 * 0.35f) * envelope,
        z
    ));

    float3 viewRay = float3(0.0f, 0.0f, 1.0f);
    float3 reflection = 2.0f * dot(n, viewRay) * n - viewRay;
    float rx = reflection.x;
    float ry = reflection.y;

    // Fake surrounding environment: dark ceiling/body above, frosted silver floor below.
    float lower = orbSmoothstep(-0.02f, 0.72f, ry);
    float3 dark = float3(0.014f, 0.020f, 0.030f);
    float3 floorColor = float3(0.76f, 0.80f, 0.85f);
    float3 environment = mix(dark, floorColor, lower);
    float centerFloor = exp(-u * u * 1.25f) * orbSmoothstep(-0.02f, 0.70f, ry) * 0.40f;
    environment += centerFloor;
    float sideShade = u * u * orbSmoothstep(-0.05f, 0.55f, ry) * (0.13f + 0.38f * audio);
    environment = max(environment - sideShade, float3(0.0f));

    // The horizon is warped by the voice spectrum. Bass opens the white core;
    // mids and highs bend the ribbon into the characteristic liquid Siri wave.
    float xfall = clamp(1.0f - u * u, 0.0f, 1.0f);
    float waveCenter = -0.035f * (1.0f - 2.8f * u * u)
        + audio * 0.17f * sin(u * 2.7f - t * 2.6f) * (0.35f + 0.65f * xfall)
        + audio * 0.10f * cos(u * 4.3f + t * 3.5f) * (0.25f + 0.75f * xfall)
        + audio * 0.10f * u * sin(t * 1.4f)
        + audio * 0.085f * xfall;
    float width = 0.040f + 0.035f * mid + 0.19f * low * audio + 0.035f * audio + 0.018f * high * audio;
    width *= 0.68f + 0.32f * xfall;
    float dy = ry - waveCenter;

    float dispersionDirection = (1.0f - audio) * -1.0f + audio * cos(t * 1.55f + u * 1.1f);
    float spread = (0.016f + 0.115f * audio) * (0.35f + 0.65f * xfall);
    float redShift = spread * dispersionDirection;
    float blueShift = -redShift;

    float counterCenter = -waveCenter * 0.68f + 0.018f * sin(u * 5.5f + t * 2.0f);
    float dy2 = ry - counterCenter;

    // White refractive core: a hairline when idle, opening into an almond while speaking.
    float almond = clamp(1.0f - pow(u / 0.86f, 2.0f), 0.0f, 1.0f);
    float horizontalCore = (1.0f - audio) * exp(-u * u * 1.35f)
        + audio * pow(almond, 1.20f);
    float coreWidth = 0.018f + audio * (0.26f + 0.23f * low) * pow(almond, 1.15f);
    float core = exp(-pow(abs(dy) / coreWidth, 5.0f)) * horizontalCore;

    float fringeWidth = width * (0.32f + 0.18f * audio) + 0.005f;
    float fringeDy = dy + coreWidth * (0.25f + 0.18f * audio);
    float fringeR = gaussian((fringeDy + redShift * 1.45f) / fringeWidth);
    float fringeG = gaussian(fringeDy / (fringeWidth * 1.72f)) * 0.88f;
    float fringeB = gaussian((fringeDy + blueShift * 1.45f) / fringeWidth);
    float narrowWidth = fringeWidth * 0.72f;
    fringeR = max(fringeR, gaussian((dy2 - redShift) / narrowWidth) * audio * 0.75f);
    fringeG = max(fringeG, gaussian(dy2 / (narrowWidth * 1.35f)) * audio * 0.58f);
    fringeB = max(fringeB, gaussian((dy2 + blueShift) / narrowWidth) * audio * 0.75f);

    float saturation = 0.58f + 1.70f * audio;
    float3 fringeSpectral = float3(fringeR, fringeG, fringeB) * saturation;
    float3 spectral = fringeSpectral;
    spectral += core * float3(2.65f, 2.55f, 2.42f);
    float xGate = (1.0f - audio) * exp(-u * u * 1.2f)
        + audio * (0.24f + 0.76f * pow(clamp(1.0f - pow(u / 1.05f, 2.0f), 0.0f, 1.0f), 0.35f));
    spectral *= xGate;
    environment += spectral * (0.88f + 0.52f * audio);

    // Fresnel meniscus. Idle is cool and restrained; speech turns the rim iridescent.
    float fresnel = pow(clamp(1.0f - z, 0.0f, 1.0f), 2.6f);
    float rimPhase = rx * 0.55f + u * 0.18f + t * 0.12f;
    float rimMix = 0.5f + 0.5f * cos(2.0f * M_PI_F * rimPhase);
    float3 idleRim = float3(0.44f, 0.62f, 0.78f);
    float3 warmRim = float3(1.0f, 0.48f, 0.05f);
    float3 coolRim = float3(0.05f, 0.72f, 1.0f);
    float3 activeRim = coolRim * (1.0f - rimMix) + warmRim * rimMix;
    float3 rimTone = idleRim * (1.0f - audio) + activeRim * audio;
    environment += fresnel * (0.26f + 0.46f * audio) * rimTone;
    environment *= 1.0f - 0.28f * orbSmoothstep(-0.45f, -0.98f, ry);
    float lowerLobe = u * u
        * orbSmoothstep(0.02f, 0.38f, v)
        * (1.0f - orbSmoothstep(0.55f, 0.92f, v))
        * audio * 0.34f;
    environment = max(environment - lowerLobe * float3(1.0f, 0.96f, 0.88f), float3(0.0f));

    // Soft exponential tone mapping: bright cores roll into white without flattening the sphere.
    float3 color = 1.0f - exp(-max(environment, float3(0.0f)) * 1.32f);
    color = pow(clamp(color, 0.0f, 1.0f), float3(0.92f));

    float whiteCoreMask = orbSmoothstep(0.32f, 0.62f, core) * (1.0f - dotMix);
    color = mix(color, float3(1.0f), whiteCoreMask * 0.92f);
    float3 boundaryLight = 1.0f - exp(-max(fringeSpectral * xGate, float3(0.0f)) * 0.65f);
    float boundaryOpacity = (0.08f + 0.32f * (1.0f - whiteCoreMask)) * (1.0f - dotMix);
    boundaryLight *= boundaryOpacity;
    color = 1.0f - (1.0f - color) * (1.0f - clamp(boundaryLight, 0.0f, 1.0f));

    // Explicit warm/cool refractive ribbons sit at the upper and lower meniscus of
    // the white core. Unlike raw RGB channel separation, these preserve the Siri
    // palette: solar gold/red on one edge and cyan/blue on the opposite edge.
    float ribbonWidth = 0.045f + 0.055f * audio;
    float upperBand = gaussian((dy + coreWidth * 0.82f) / ribbonWidth) * audio;
    float lowerBand = gaussian((dy - coreWidth * 0.72f) / (ribbonWidth * 1.15f)) * audio * 0.62f;
    float bandSum = max(upperBand + lowerBand, 1e-4f);
    float centerWeight = exp(-u * u * 1.7f);
    float edgeWeight = 1.0f - centerWeight;
    float3 warmRibbon = float3(1.0f, 0.16f, 0.01f) * edgeWeight
        + float3(1.0f, 0.56f, 0.01f) * centerWeight;
    float3 coolRibbon = float3(0.06f, 0.20f, 1.0f) * edgeWeight
        + float3(0.00f, 0.62f, 1.0f) * centerWeight;
    float warmPhase = 0.5f + 0.5f * cos(t * 1.15f + u * 0.35f);
    float3 upperRibbonColor = coolRibbon * (1.0f - warmPhase) + warmRibbon * warmPhase;
    float3 lowerRibbonColor = coolRibbon * warmPhase + warmRibbon * (1.0f - warmPhase);
    float3 ribbonColor = (upperRibbonColor * upperBand + lowerRibbonColor * lowerBand) / bandSum;
    float ribbonMask = clamp((upperBand + lowerBand) * xGate * 1.25f, 0.0f, 1.0f) * (1.0f - dotMix);
    color = mix(color, ribbonColor, ribbonMask * 0.60f);

    // Processing is the same reflective sphere reduced to monochrome, then overlaid
    // with the collapsing dot / six-dot liquid constellation.
    if (dotMix > 0.001f) {
        float lowerP = orbSmoothstep(-0.01f, 0.76f, ry);
        float proc = 0.006f + 0.64f * lowerP;
        proc += exp(-u * u * 1.6f) * orbSmoothstep(0.03f, 0.58f, ry) * 0.11f * ringExpand;
        proc *= 1.0f - 0.28f * u * u * orbSmoothstep(-0.05f, 0.50f, ry);
        float3 processingColor = float3(proc);

        float ringRadius = 0.45f * ringExpand;
        float baseRotation = t * 0.68f;
        float waveRotation = t * 7.2f;
        float field = 0.0f;
        float glow = 0.0f;
        for (int k = 0; k < 6; ++k) {
            float angle = baseRotation + float(k) * 1.04719755f;
            float2 center = ringRadius * float2(cos(angle), sin(angle));
            float2 delta = float2(u, v) - center;
            float dist2 = dot(delta, delta);
            float pulse = pow(0.5f + 0.5f * cos(angle - waveRotation), 1.6f);
            float singleRadius = 0.12f * dotScale;
            float ringDotRadius = 0.055f + 0.090f * pulse;
            float dotRadius = mix(singleRadius, ringDotRadius, ringExpand);
            float weight = (1.0f - ringExpand) / 6.0f + ringExpand;
            float dotRadius2 = dotRadius * dotRadius;
            field += weight * dotRadius2 / (dist2 + 0.12f * dotRadius2 + 1e-4f);
            float haloRadius = dotRadius * (1.4f + 0.7f * pulse);
            glow += weight * exp(-dist2 / (2.0f * haloRadius * haloRadius + 1e-4f));
        }

        float coreMask = orbSmoothstep(0.88f, 1.12f, field);
        float haloMask = clamp(glow * (0.045f + 0.16f * ringExpand), 0.0f, 0.55f);
        float dotLight = clamp(coreMask + haloMask * (1.0f - coreMask), 0.0f, 1.0f);
        processingColor = mix(processingColor, float3(1.0f), dotLight);
        color = mix(color, processingColor, dotMix);
    }

    // A neutral highlight keeps the initial pill legible without drawing outside its shape.
    if (pillMix > 0.001f) {
        float specular = gaussian((u + 0.48f) * 3.2f) * gaussian((v + 0.42f) * 2.7f);
        color = mix(color, float3(1.0f), specular * pillMix * 0.28f);
    }

    return half4(half3(clamp(color, 0.0f, 1.0f)), 1.0h);
}
