#!/bin/bash

DEVICE_ID=DD5116D8-E681-5840-913F-7DF2EB3428CE

BUILD_DIR="./build"

APP_PATH=$(xcodebuild \
  -project src/myfirstios/myfirstios.xcodeproj \
  -scheme myfirstios \
  -configuration Release \
  -showBuildSettings | grep CONFIGURATION_BUILD_DIR | awk '{print $3}')

echo "$APP_PATH"

xcodebuild \
  -project src/myfirstios/myfirstios.xcodeproj \
  -scheme myfirstios \
  -configuration Release \
  -destination "id=$DEVICE_ID" \
  -derivedDataPath "$BUILD_DIR" \
  build

xcrun devicectl device install app \
  --device "$DEVICE_ID" \
  "$APP_PATH/myfirstios.app"