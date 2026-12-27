#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT="$ROOT_DIR/src/woa-ios-swift.xcodeproj"
SCHEME="woa-ios-swift"
CONFIGURATION="Debug-Test"
DEVICE_ID="DD5116D8-E681-5840-913F-7DF2EB3428CE"
BUILD_DIR="$ROOT_DIR/build"
APP_PATH="$BUILD_DIR/Build/Products/$CONFIGURATION-iphoneos/woa-ios-swift.app"

if [[ "${1:-}" == "--help" ]]; then
  echo "Usage: scripts/build-and-deploy.sh [--help]"
  echo "Builds the app and installs it on the configured iPhone."
  exit 0
fi

xcodebuild \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -configuration "$CONFIGURATION" \
  -destination "id=$DEVICE_ID" \
  -derivedDataPath "$BUILD_DIR" \
  build

xcrun devicectl device install app \
  --device "$DEVICE_ID" \
  "$APP_PATH"