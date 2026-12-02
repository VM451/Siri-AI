# AGENTS

- Regenerate after adding/removing source files: `xcodegen`.
- Build: `./Scripts/build-dev.sh`; test fast suites: `./Scripts/test-fast.sh --filter <SuiteName>`.
- macOS run is background-only through `cua-driver launch_app` after `lsregister -f`; never shell-open the app.
- Strict MVVM folder-by-feature; Swift files ≤300 lines, views ≤150 lines, one primary type per file.
- Use token-only sizing/spacing from `SiriAI/Design`; no third-party dependencies.
- Deployment target is macOS 27.0; never lower it.
- Do not weaken entitlements or commit secrets.
- Keep `release/update-manifest.json` valid before distributed release; the update gate is mandatory.
- Verified 2026-12-01: Fast and Full xcodebuild test plans pass; final visual proof is `.verification/siri-final.png`; Foundation Models proof is `.verification/siri-final-ai-proof.png` (`READY` response).
- Mandatory-update release automation: `Scripts/publish-update-manifest.sh` validates the HTTPS update destination before advancing `release/update-manifest.json` minimums.
- Never commit `.asc-web-session.json`; it is a live Apple web session secret and has been removed.
