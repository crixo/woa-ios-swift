#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT="$ROOT_DIR/src/woa-ios-swift.xcodeproj"
SCHEME="woa-ios-swift"
DESTINATION="${IOS_SIMULATOR_DESTINATION:-platform=iOS Simulator,name=iPhone 17 Pro}"

if [[ "${1:-}" == "--help" ]]; then
  echo "Usage: scripts/test.sh [--help]"
  echo "Set IOS_SIMULATOR_DESTINATION to select an installed iOS Simulator."
  exit 0
fi

xcodebuild \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -destination "$DESTINATION" \
  test
