---
name: Tests
description: How to write and place tests
applyTo: "woa-ios-swift/tests/**/*.swift,tests/**/*.swift"
---

# Tests

- Every new or changed feature gets tests, unless the user excludes them.
- Cover the happy path. Add error and edge cases only when asked, or when fixing a bug (add the test that reproduces it).
- Mirror the feature folders: `tests/<Feature>/<Type>Tests.swift`.
- Use the framework already in the project. If there are no tests yet, use Swift Testing on Xcode 16+, otherwise XCTest. UI tests use XCTest.
- Test logic, not SwiftUI layout.
- No real network, Keychain or backend. Use a small hand-written fake.
- Tests must not depend on each other or on execution order.
- New test files must belong to the test target.
- Never delete or weaken a test just to make it pass.
