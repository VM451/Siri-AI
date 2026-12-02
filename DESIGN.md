# Design

<!-- impeccable:design-schema 1 -->

## World

Native macOS Liquid Glass conversation UI, derived directly from the supplied Siri AI reference screenshots: white detail canvas, light-gray sidebar, black primary text, gray secondary text, circular glass controls, a monochrome Siri orb, and content-width chat typography.

## Tokens

Canonical implementation lives in `SiriAI/Design/AppSpacing.swift`, `AppSizes.swift`, `AppColors.swift`, and `AppFonts.swift`. Numeric dimensions are not authored at component call sites.

## Data

The application ships without seeded conversations, canned assistant responses, fixture imagery, or synthetic voice-state content. Conversation content and attachments come only from the user, Apple Intelligence responses, or CloudKit-synced user data. Automated-test fixtures remain isolated in the test target.

## Surfaces

- Conversation sidebar: grouped by recency, list/grid display modes, selected-row gray capsule, optional image thumbnails.
- Detail: empty state, large Siri-symbol watermark for new conversations, right-aligned user bubbles, full-width assistant markdown, centered Return-to-send composer without a separate send button.
- Voice mode: environment-reflective Siri orb with a dark upper dome, restrained iridescent horizon, frosted lower hemisphere, audio-reactive white meniscus, monochrome processing dot constellation, and glass circular side controls.
- Settings: native macOS Form, Sign in with Apple, model routing, CloudKit, update status.
