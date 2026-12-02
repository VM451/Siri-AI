#!/bin/bash
set -euo pipefail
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
  -quiet build
