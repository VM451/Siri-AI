#!/bin/bash
set -euo pipefail
FILTER=""
if [[ "${1:-}" == "--filter" && -n "${2:-}" ]]; then
  FILTER="-only-testing:SiriAITests/$2"
fi
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
/Users/nitiptc/.agents/bin/agent-heavyweight xcodebuild \
  -project SiriAI.xcodeproj \
  -scheme SiriAI \
  -configuration Debug \
  -destination 'platform=macOS' \
  -derivedDataPath .build/DerivedData \
  -jobs 4 \
  -skipMacroValidation \
  -skipPackagePluginValidation \
  -disableAutomaticPackageResolution \
  -quiet test $FILTER
