# Happy-path testing gaps

## Prompt

Add deterministic XCTest coverage for the missing successful user journeys
identified in [the screen coverage report](../testing.md#screen-coverage-report).
Test observable screen behavior as well as the supporting logic; a mocked service
request alone does not demonstrate that a screen works.

## Scope

- Fix the nested lookup test methods and their local helper in
  [PazienteAPITests.swift](../../tests/Paziente/PazienteAPITests.swift) so the
  suite compiles and the lookup tests are independently discoverable. Preserve
  their assertions and cover successful lookup loading.
- Cover successful sign-in with a fake authentication provider and navigation
  to patient search; do not use Google credentials.
- Cover patient search with results and navigation to a patient, patient detail
  loading, and successful patient creation and editing.
- Cover consultation detail display and successful consultation creation and
  editing.
- Cover successful creation and editing of remote anamnesis, exams, treatments,
  evaluations and next anamnesis, including updating the displayed data after
  saving.
- For each form, exercise valid input and successful submission, including any
  required configuration and lookup data. Add focused request/response tests
  where supporting service operations lack happy-path assertions.

Review the current screens and tests before implementation; reuse existing
coverage rather than duplicating it. Test visible navigation, input, save and
result behavior with XCTest UI tests. Use unit tests for non-visual logic and
request construction. Add only the minimal test-target setup and injection
needed for deterministic fakes; keep production behavior unchanged.

## Constraints

- Work only in this repository. Do not call a real backend, Google sign-in,
  Keychain or external network. Use isolated fixtures and fake responses.
- Use XCTest and the existing OpenAPI contract; do not add dependencies.
- Keep tests independent and preserve existing assertions.
- Do not add unrelated corner-case or error-path tests as part of this task.
- Keep the Xcode project and test scheme in sync with any new test files or
  targets.

## Acceptance criteria

- Every screen in the coverage report has at least one independently runnable
  happy-path UI test, and the create/edit journeys above are exercised.
- Supporting successful service calls verify the request and decoded response
  where not already covered.
- Tests use fakes and do not require live credentials or a running backend.
- Update [the testing guide](../testing.md) with the actual direct and indirect
  coverage, test locations and remaining gaps. Do not present selected-scenario
  percentages as overall feature or code coverage.
- Run `bash scripts/test.sh` on macOS with Xcode and an installed simulator;
  report any verification that cannot be run.
