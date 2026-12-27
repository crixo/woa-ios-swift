# Feature description
Consulto Details screen view contains a header section with all consulto's properties and 4 body's sections: a section for `anamnesi_prossima`,  and a section for each consulto's collection such as `trattamenti`, `valutazioni`, and `esami`.

# Constraints
- While the header section is always visible, the other 4 sections are collapsable.
- Each sreen view contains a button to navigate back to the previous view
- Use woa-openapi.json for data retrieval and data structure.
- Use WOAAPIBaseURL from Info.plist to get base backend url.

# Acceptance criteria
- The 4 body sections are displayed same as Patient's details using a collapse mode visual.
- The header section is fixed on top with no collapse mode.
- Each collection has an `add` button to show a dedicated screen to create a new entity.
- `Consulto` section has an `edit` button to open a dedicated screen to modify the entity
- `anamnesi_prossima` has an `add` button, if the enitity does not exit yet for that consulto, or an `edit` button to open a screen to add or modify it.

## Implementation

The consultation detail is reached from the patient details. Its in-memory data is assembled from individual REST responses, not a backend graph endpoint. The header is non-collapsible and the anamnesi prossima, esami, trattamenti and valutazioni sections use disclosure groups.

Consultation details and its forms use the navigation stack's back button.

The esami, trattamenti and valutazioni sections show an empty message when appropriate and always offer an add action when expanded, including when entries already exist.

Consultations are retrieved with `GET /pazienti/{patientId}/consulti`. For each consultation, all pages are retrieved from `GET /pazienti/{patientId}/consulti/{consultationId}/esami`, `/trattamenti`, `/valutazioni` and `/anamnesi-prossime`. An empty anamnesi-prossime collection enables creation; one entry enables editing. Multiple entries are reported as a loading error because the detail screen represents a single anamnesi prossima.

The consultation and collection forms use the REST endpoints defined in `backend-reference/woa-openapi.json`. The anamnesi prossima form and service share the nested `AnamnesiProssima.AnamnesiProssimaRequest` payload type. A saved form updates the in-memory graph so the detail screen reflects the result without a separate reload.

Date fields use date-only pickers and read-only dates use `dd/MM/yyyy` in the device's local time zone. Existing timestamps are preserved when the date is not edited; the API still receives ISO date-time strings.

## Key files

| File | Role |
| --- | --- |
| `src/woa-ios-swift/Paziente/ConsultoDetailView.swift` | Consultation detail and section navigation |
| `src/woa-ios-swift/Paziente/ConsultoGraph.swift` | In-memory consultation and collections |
| `src/woa-ios-swift/Paziente/PazienteService.swift` | REST calls for consultation entities |
| `src/woa-ios-swift/Paziente/*FormView.swift` | Dedicated add/edit forms |
| `src/woa-ios-swift/Localization/Localizable.xcstrings` | Italian UI labels |

## Tests

Individual endpoint loading, collection pagination, empty collections, request failures and anamnesi prossima request encoding are covered by `tests/Paziente/PazienteAPITests.swift`. Network tests use a fake network. Run `bash scripts/test.sh` on macOS with Xcode.