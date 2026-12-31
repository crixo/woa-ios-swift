# Testing

## Current scope

The project has two test types: 31 unit-test methods and 4 rendered UI tests:
[PazienteAPITests.swift](../tests/Paziente/PazienteAPITests.swift) and
[PazienteFormsUITests.swift](../tests/PazienteUITests/PazienteFormsUITests.swift).

Both suites use XCTest and most test methods run on `@MainActor`. The counts
below are based on static review, not a verified test run or an Xcode coverage
report.

## Test types

- **XCTest unit tests** use `@testable import woa_ios_swift` and fake
  `URLSession` instances. They cover API requests and responses, date and
  required-field logic, form view-model validation/saves, and saved graph
  updates without rendering SwiftUI.
- **XCUITest UI tests** launch the app and drive visible controls. They cover
  fake sign-in into patient search, searching and opening a patient, editing a
  patient and consultation, and creating/reopening an evaluation to verify its
  saved value is displayed.

## Strategy

Tests do not call a real backend. For network-dependent tests, injected
`URLSession` instances use custom `URLProtocol` handlers returning controlled
JSON and HTTP statuses; token providers return a test token. UI-test launch
arguments select the fixture-backed service, and the authentication/search
route also injects fake authentication. The default app composition continues
to use Google sign-in and the configured backend. No `#if DEBUG` branch is
used.

The suite covers:

- URL construction, query parameters and Bearer authorization.
- OpenAPI JSON decoding and `Codable` field names.
- Request bodies, HTTP methods and optional-field omission.
- HTTP success and failure responses.
- Date parsing and Italian date display.
- Required-fields configuration matching.
- Patient form state and save behavior.
- Injectable patient, consultation and child-form view models, including
  required-field and lookup loading, validation guards and create/update saves.
- Parent patient and consultation detail view-model graph updates after saved
  patient, consultation or child-entity results.
- Rendered fake sign-in, patient search and navigation to patient details.
- Rendered patient and consultation editing plus evaluation creation/reopening,
  including assertions that saved values appear in the detail UI.
- Patient detail collection loading and pagination.
- Successful patient search and required-fields configuration requests.
- Successful consultation create/update and exam, treatment, evaluation and
  next-anamnesis create/update requests, including decoded response values.

The custom URL protocols are:

| Fixture | Scope |
| --- | --- |
| `PatientFormURLProtocol` | Patient create and update requests |
| `PatientCreationURLProtocol` | Consultation and remote anamnesis create/update requests |
| `LookupURLProtocol` | Province, anamnesis and exam lookup responses |
| `HappyPathURLProtocol` | Search, required-fields, consultation and child-entity successful requests |
| `PatientDetailsURLProtocol` | Patient and consultation detail collections |
| `PazienteUITestURLProtocol` | Fixture-backed requests made by the UI-test app |

`UITestAuthenticationProvider` supplies in-memory sign-in state and a test
token to the UI-test app composition.

## Top-level test coverage

### Networking and models

- Search URL, filter query and Bearer token.
- Successful search response decoding.
- Patient response decoding.
- Required-fields response decoding and entity/field matching.
- Successful required-fields endpoint loading.

### Dates

- Italian `dd/MM/yyyy` display.
- ISO8601 timestamp formats.
- Invalid dates.
- Time-zone-dependent day conversion.

### Patient form

- Create with all fields.
- Create with the required fields.
- Load required-field and province configuration through `PazienteFormViewModel`.
- Exercise create/edit validation and save with fake-backed `URLSession`.
- Assert create/edit results update `PazienteDetailViewModel` patient graph data.
- Update supported fields.
- Update province, email and birth date.
- Prevent unsupported clearing.
- Report save failures.

### Consultations and child entities

- Create and update consultation requests and decode their responses.
- Create and update exam, treatment and evaluation requests and decode their
  responses.
- Create and update next-anamnesis requests and decode their responses.
- Encode the next-anamnesis request using OpenAPI field names.
- Create remote anamnesis and consultation data.
- Update remote anamnesis.
- Omit unchanged optional fields.
- Propagate creation failures.

### Patient details

- Load the patient and every child collection through individual endpoints.
- Load all pages for paginated collections.
- Handle empty collections.
- Propagate collection failures.
- Reject invalid pagination.
- Reject multiple next-anamnesis entries.

### Rendered form interactions

- Edit a patient name and assert the patient detail view reflects the saved name.
- Edit a consultation problem and assert the updated detail value.
- Create an evaluation, assert the new detail entry, and reopen it to verify the
  saved value is displayed in the form.

### Rendered authentication and search

- Sign in through an injected in-memory authentication provider and assert
  navigation to patient search.
- Search for a patient, select the result and assert patient details load.

## Remaining UI coverage gaps

`AuthenticationSession` accepts an `AuthenticationProviding` implementation,
allowing the UI-test app launch to inject in-memory auth and a fixture service
without touching Keychain, Google sign-in or the live backend. The ordinary
launch uses `GoogleAuthService`; no `#if DEBUG` branch is used.

The current suite does not cover:

- SwiftUI layout or visual appearance beyond the tested form/detail paths.
- Navigation and tapping controls outside the tested sign-in/search and
  patient-to-consultation-to-evaluation paths.
- Accessibility labels or Dynamic Type beyond the controls needed by these tests.
- Sign-in cancellation/failure and patient-search failure rendered states.
- Rendered validation and save behavior in the other patient, consultation and
  child forms.
- Visual display of saved anamnesis, exam, treatment and other untested values.
- A real running Node.js backend.
- Physical-device testing.
- Required-field enforcement and save guards through rendered controls in
  every form.
- Most OpenAPI response-status and decoding branches.

## Screen coverage report

The inventory counts 12 screen views, treating the patient create/edit form as
one screen and consultation create/edit as two. Reusable controls are excluded.
There are **7/12 screens with direct UI tests**: sign-in, patient search,
patient details, patient form, consultation details, consultation editing and
evaluation form. All 12 screens have at least one of the selected happy-path or
corner-case scenarios below asserted; the five without direct UI tests have
only underlying service/model coverage.

Each row selects one happy-path scenario (H) and one corner-case scenario (C).
The percentage is the number of these **two selected scenarios** with an
assertion, divided by two. It is not a percentage of all screen features, code,
branches or possible cases. A different checklist yields different percentages.
The direct UI-test column names the rendered scenarios; `No` means no direct
UI test covers that screen. An assertion in source does not mean it has passed.

| Screen | Happy path (H) | Corner case (C) | Selected scenarios | Direct UI test |
| --- | --- | --- | --- | --- |
| [Sign-in](../src/woa-ios-swift/ContentView.swift) | Fake sign-in to patient search: asserted | Sign-in cancellation/failure: no test | 1/2 (50%) | Fake sign-in opens search |
| [Patient search](../src/woa-ios-swift/Paziente/PazienteSearchView.swift) | Search result and navigation to patient: asserted | Search failure handling: no test | 1/2 (50%) | Search result opens details |
| [Patient details](../src/woa-ios-swift/Paziente/PazienteDetailView.swift) | Detail data loading: asserted | Empty collections: asserted | 2/2 (100%) | Patient saved name; search navigation |
| [Patient form](../src/woa-ios-swift/Paziente/PazienteFormView.swift) | Fake-backed create/edit loading, validation and graph update: asserted | Unsupported clearing and save failure: asserted | 2/2 (100%) | Edit name and save |
| [Consultation details](../src/woa-ios-swift/Paziente/ConsultoDetailView.swift) | Consultation child data loading: asserted | Multiple next-anamnesis entries rejected: asserted | 2/2 (100%) | Updated problem and evaluation |
| [Consultation creation](../src/woa-ios-swift/Paziente/ConsultoCreateView.swift) | Create model, save and patient graph update: asserted | Required-field guard: asserted | 2/2 (100%) | No |
| [Consultation editing](../src/woa-ios-swift/Paziente/ConsultoFormView.swift) | Update request and response: asserted | Invalid-date save guard: no test | 1/2 (50%) | Edit problem and save |
| [Exam form](../src/woa-ios-swift/Paziente/EsameFormView.swift) | Create and update requests and responses: asserted | Required-field save guard: no test | 1/2 (50%) | No |
| [Treatment form](../src/woa-ios-swift/Paziente/TrattamentoFormView.swift) | Create and update requests and responses: asserted | Required-field save guard: no test | 1/2 (50%) | No |
| [Evaluation form](../src/woa-ios-swift/Paziente/ValutazioneFormView.swift) | Create and update requests and responses: asserted | Required-field save guard: asserted | 2/2 (100%) | Create and reopen |
| [Remote anamnesis form](../src/woa-ios-swift/Paziente/AnamnesiRemotaFormView.swift) | Create and update service requests: asserted | Create failure: asserted | 2/2 (100%) | No |
| [Next anamnesis form](../src/woa-ios-swift/Paziente/AnamnesiProssimaFormView.swift) | Request encoding and create/update requests and responses: asserted | Save failure: no test | 1/2 (50%) | No |

Happy paths represent normal successful inputs; corner cases include invalid,
empty or failing inputs. An underlying service assertion does not exercise a
button, navigation, validation, rendering or accessibility. For example, 100%
above means only that both selected underlying scenarios have assertions, not
that a screen is fully tested. Direct UI tests cover only the named flows, not
every interaction on those screens. The earlier unmeasured screen estimates
should not be treated as coverage metrics.

The relevant tests are in
[PazienteAPITests.swift](../tests/Paziente/PazienteAPITests.swift) and
[PazienteFormsUITests.swift](../tests/PazienteUITests/PazienteFormsUITests.swift).
The UI suite uses stable accessibility identifiers to drive rendered controls
and assert saved state.

## Running tests

From the repository root on macOS:

```bash
bash scripts/test.sh
```

This runs all unit and UI tests in the shared `woa-ios-swift` scheme on the
iPhone Simulator target:

```text
platform=iOS Simulator,name=iPhone 17 Pro
```

Set `IOS_SIMULATOR_DESTINATION` to use an installed simulator with another name.

## Adding tests

Place unit tests under `tests/<Entity>/` and UI tests under
`tests/<Entity>UITests/`. Keep `Paziente` tests in
`tests/Paziente/` and `tests/PazienteUITests/`, respectively, mirroring the
entity folder convention used by the app. Use small `URLProtocol` fakes for
network behavior, keep tests independent, and do not depend on a real backend
or execution order.

When screens or tests change, review this page against the current source.
The `test-coverage` agent can perform that review when explicitly invoked;
an agent does not run automatically or monitor the repository.
