# woa-ios-swift

SwiftUI iOS client for the WOA backend.

## Features
- [Patient search, creation and details](docs/patient-search.md)
- [Patient full details](docs/features/002_patient-full-details.md)
- [Consulto details and editing](docs/features/003_consulto-details.md)
- [Lookup dropdown fields](docs/features/003_lookups.md)
- [Required fields configuration](docs/features/004_required-fileds-configuration.md)
- [Test coverage](docs/testing.md)
- [Test coverage gap prompt](docs/features/005_test-coverage-gaps.md)
- [Happy-path testing prompt](docs/features/006_happy-path-testing.md)

## Configuration
Set the HTTPS API root in `src/woa-ios-swift/Resources/Config.xcconfig` using `WOA_API_BASE_URL`.

## Build and tests
- Run `bash scripts/test.sh` on macOS with Xcode to run unit tests.
- Run `bash scripts/build-and-deploy.sh` to build and install on the configured iPhone.
