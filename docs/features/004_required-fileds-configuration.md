# Feature description
Enforce mandatory fields for each entity's form screens according to required fields api endpoint.

# Constraints
- Each entity field must be validated against the required fields API endpoint to determine if it is mandatory within the related form screen.
- Consider date fields mandatory by default, unless specified otherwise by the required fields configuration.
- API specification field constraints wins over the required fields configuration if there is a conflict between the two.

# Acceptance criteria
- Required fields configuration should be used to provide an indication of which fields are mandatory within each entity's form screen.
- Required fields should be enforced at the UI level, preventing form submission if mandatory fields are not filled.
- UI uses only the required fields configuration to visually indicate which fields are mandatory within each entity's form screen; Open APIs entiteies specifications are not used to determine which fields are mandatory unless there is a conflict with the required fields configuration.

## Key files
| File | Role |
| --- | --- |
| `src/woa-ios-swift/Paziente/RequiredFieldsConfiguration.swift` | Decodes `GET /required-fields` and matches `entity` and `field` names case-insensitively. |
| `src/woa-ios-swift/Paziente/PazienteService.swift` | Loads the authenticated required-fields configuration. |
| `src/woa-ios-swift/Paziente/*FormView.swift` | Loads the configuration and disables save while mandatory values are missing. |

## Backend endpoint
- `GET /required-fields`

Required fields use the entity and field names from the OpenAPI contract, for example `paziente.nome`, `consulto.data`, and `esame.tipo`.

Date fields are mandatory by default. The OpenAPI `required` arrays take precedence over an optional or conflicting backend configuration.

## Tests
Required-fields matching is covered by `tests/Paziente/PazienteAPITests.swift`. Run `bash scripts/test.sh`.

