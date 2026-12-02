# Product

<!-- impeccable:product-schema 1 -->

## Platform

macOS 27 native SwiftUI application.

## Stack

Explicitly requested: native Swift, SwiftUI, Apple Foundation Models in automatic on-device/Private Cloud Compute mode, CloudKit private-database sync, Sign in with Apple, Apple Liquid Glass 2026, HIG, strict MVVM folder-by-feature.

## Users

Mac users who want a Siri-shaped Apple Intelligence conversation workspace. Inferred from the explicit clone brief; no separate audience interview was required by the user goal.

## Product Purpose

Recreate the supplied Siri AI reference as closely as possible on macOS while keeping conversations local-first, iCloud-synced, and generated through Apple's Foundation Models infrastructure.

## Capabilities and Constraints

- Visual fidelity target: the exact screenshots in `/Users/nitiptc/Desktop/Siri AI`.
- Automatic model routing: on-device Foundation Model for ordinary prompts, Private Cloud Compute for large/attachment-rich or unavailable-device cases.
- CloudKit private database; no third-party backend or analytics.
- Sign in with Apple identity surface in Settings.
- Remote-controlled mandatory update gate for distributed builds; Debug local development may bypass the network gate unless explicitly enforcing it.
- No third-party dependencies.

## Brand Commitments

Use the Siri interaction language and monochrome conversational visual system visible in the supplied references, without copying Apple-private assets.
