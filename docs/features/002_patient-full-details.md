# Feature description
Patient details view must contain 4 sections: a header to identify the patient, all patient properties, list of `anamnesi remote` and list of `consulti`

# Constraints
- While the header section is always visible, the other 3 sections are collapsable.
- Each screen view contains a button to navigate back to the previous view

# Acceptance criteria
- When the 3 collapsable sections are hidden, only the section title is visible
- The header contains `cognome`, `nome`, `data_nascita`; the patient ID appears in the properties section.
- The second section contains all patient properties
- The third and fourth sections contain minimal data to identify each entry and links to edit or view its details.
- In the third and fourth sections, `anamnesi remote` and `consulti`, if no entries are available, display a message indicating that the list is empty and provide a button to create a new entry in a dedicated view.
- Adding new `anamnesi remote` and `consulti` should be always possible if other entities already exist.
- Patient details provide an action to edit the patient's writable properties.

## Creating entries

Each expanded collection section links to a dedicated creation form, whether or not entries already exist. Empty collections also show an empty-state message. Saving sends `POST /pazienti/{patientId}/anamnesi-remote` or `POST /pazienti/{patientId}/consulti` and immediately adds the returned entry to the patient details. Remote anamnesis requires a positive type and optionally accepts a date and description; consultation requires a date and optionally accepts an initial problem. Selecting a remote anamnesis opens the same form prefilled for editing; saving uses `PUT /pazienti/{patientId}/anamnesi-remote/{id}` and replaces the entry with the server response. A saved date can be changed but not removed because the API does not accept a null date; a description can be cleared.

Patient details and its creation forms use the navigation stack's back button.

Patient creation and editing use the same form and the `POST /pazienti` and `PUT /pazienti/{id}` endpoints. The server assigns the ID. A successful edit updates the patient header and properties without discarding the loaded collections.

### Fix required on Backend
The backend rejects null for optional properties and leaves omitted fields unchanged. Updates omit unchanged optional properties. Existing province, email and birth date therefore cannot be cleared: the form prevents saving if they are removed, but allows replacing them. Other optional text fields can be cleared using an empty string. Revisit this decision if the backend adds explicit clearing support.

The forms are `AnamnesiRemotaFormView.swift` and `ConsultoCreateView.swift`; requests are implemented in `PazienteService.swift`. API tests are in `tests/Paziente/PazienteAPITests.swift` and run with `bash scripts/test.sh` on macOS with Xcode.


## What it does
The patient detail screen loads the patient and related entities through individual REST endpoints and shows a non-collapsible identification header. Patient properties, remote anamneses and consultations are presented in collapsible sections. Remote anamneses open their editing form; consultations open the consultation detail screen.

Data retrieval uses `GET /pazienti/{id}`, `GET /pazienti/{patientId}/anamnesi-remote` and `GET /pazienti/{patientId}/consulti`. Consultation collections are loaded through their nested endpoints as described in [Consulto details](003_consulto-details.md). All collection pages are retrieved; failures show the existing error/retry state instead of incomplete details. The app never calls `/pazienti/graph` or `/pazienti/{id}/graph`.

Dates are displayed as `dd/MM/yyyy`; timestamps use the device's local time zone, while date-only values keep their calendar day. Date entry uses date-only pickers, and API date formats remain unchanged.

## Key files
| File | Role |
| --- | --- |
| `src/woa-ios-swift/Paziente/PazienteDetailView.swift` | Patient details layout and entity navigation |
| `src/woa-ios-swift/Paziente/PazienteGraph.swift` | In-memory details assembled from individual responses |
| `src/woa-ios-swift/Paziente/PazienteService.swift` | Loads individual entities and all collection pages |
| `tests/Paziente/PazienteAPITests.swift` | Individual endpoint, pagination and failure tests using a fake network |

## Common tasks
### Change remote anamnesis fields
1. Update `AnamnesiRemotaFormView` and the corresponding request in `PazienteService` according to the OpenAPI contract.
2. Update the localized labels and API tests.

## Tests
Run `scripts/test.sh` to execute the patient API tests.