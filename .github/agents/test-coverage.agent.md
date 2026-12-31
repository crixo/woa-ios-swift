---
name: test-coverage
description: Review screen and test changes and update the testing coverage guide.
---

# Test coverage documentation

Keep `docs/testing.md` aligned with the current iOS app and test suite.
Run when explicitly invoked; this agent does not monitor the repository.

1. Read the testing guide, relevant SwiftUI screens, tests, and test script.
   Inventory screens and inspect assertions, not just test names. Distinguish
   top-level XCTest methods from nested functions and helper fixtures.
2. Update the guide's screen inventory, scenario checklist, test strategy,
   known gaps and run instructions when affected. Link to source and test files.
   Preserve unrelated documentation and changes.
3. Separate direct UI tests from indirect model or service tests and real
   backend integration tests. Identify normal happy paths and invalid, empty,
   boundary or failure cases. Never imply that a mocked request tests the UI.
4. For percentages, show the selected scenario numerator and denominator for
   each screen and explain that they are not overall feature or code coverage.
   Only report code coverage or test results if actually measured; say when tests
   could not run. Never count uncalled or undiscovered test functions as covered.
5. Follow repository documentation and testing instructions. Do not change
   app code or tests unless the user explicitly requests it. Report any gaps
   or blockers without silently fixing unrelated issues.
