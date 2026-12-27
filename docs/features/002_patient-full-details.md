# Feature description
Patient details view must contain 4 sections: a header to identify the patient, all patient properties, list of `anamnesi remote` and list of `consulti`

# Constraints
- While the header section is always visible, the other 3 sections are collapsable.
- Each sreen view contains a button to navigate back to the previous view

# Acceptance criteria
- When the 3 collapsable sections are hidden, only the section title is visible
- The header contains (`ID`), `cognome`, `nome`, `data_nascita`.
- The second section contains all patient properties
- The thirth and fourth sections contains minimal data to idetify the entry and a button to navigate entity details. Do not implement the full view for now, just create a placeholder to allow navigation

## What it does
The patient detail screen loads the complete patient graph and shows an always-visible identification header. Patient properties, remote anamneses and consultations are presented in collapsible sections. Each remote anamnesis and consultation navigates to a placeholder detail screen.

## Key files
| File | Role |
| --- | --- |
| `src/woa-ios-swift/Paziente/PazienteDetailView.swift` | Patient details layout and navigation placeholders |
| `src/woa-ios-swift/Paziente/PazienteGraph.swift` | Complete patient graph response |
| `src/woa-ios-swift/Paziente/PazienteService.swift` | Loads the graph from `GET /pazienti/{id}/graph` |
| `tests/Paziente/PazienteAPITests.swift` | Graph request and decoding tests |

## Common tasks
### Add a real remote anamnesis or consultation detail screen
1. Replace the placeholder `NavigationLink` destination in `PazienteDetailView`.
2. Add the entity screen under `Paziente/` and keep the OpenAPI route and Italian entity name.
3. Add localized labels and test the entity data decoding.

## Tests
Run `scripts/test.sh` to execute the patient API tests.