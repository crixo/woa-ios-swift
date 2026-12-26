# woa-ios-swift

SwiftUI iOS client for the WOA backend.

## Features
- [Patient search, creation and details](docs/patient-search.md)

## Configuration
Set the HTTPS API root in `src/woa-ios-swift/Resources/Config.xcconfig` using `WOA_API_BASE_URL`. The current local value is `https://localhost:8787`; a device or hosted CI simulator needs an API host and trusted TLS certificate that it can reach.

## Build and tests
- Run `bash scripts/test.sh` on macOS with Xcode to run unit tests.
- Run `bash scripts/build-and-deploy.sh` to build and install on the configured iPhone.
