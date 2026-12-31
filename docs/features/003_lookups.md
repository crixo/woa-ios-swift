# Feature description
Lookup properties retrieve data from the backend using the lookup endpoints defined in woa-openapi.json.

# Constraints
- Use a dropdown or similar UI component to display lookup options.
- Use `descrizione` property from the lookup response to display the option's label.
- Use `ID` or `sigla` property from the lookup response to display the option's value.

## Key files
- [PazienteService.swift](../../src/woa-ios-swift/Paziente/PazienteService.swift): loads lookup arrays from the authenticated backend endpoints.
- [LookupPicker.swift](../../src/woa-ios-swift/Paziente/LookupPicker.swift): reusable SwiftUI dropdown that stores a lookup value while showing `descrizione`.

## Backend endpoints
- `GET /lookup/province`
- `GET /lookup/anamnesi`
- `GET /lookup/esami`

# Acceptance criteria
- The following properties should be displayed using lookup components:
    - `Patient.prov`
    - `RemoteAnamnesis.tipo`
    - `Exam.tipo`