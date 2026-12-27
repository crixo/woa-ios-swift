# Patient search

## What it does
After signing in, the app searches patients as a free-text criterion is entered. Results show a patient's name and city, link to the full patient record, and provide access to a creation form for all writable patient properties.

After successful creation, the form closes, a confirmation appears for four seconds (or until dismissed), and any active search is refreshed. Failed saves remain on the form with an error.

## Key files
| File | Role |
| --- | --- |
| `src/woa-ios-swift/Paziente/PazienteSearchView.swift` | Search field, result suggestions and navigation |
| `src/woa-ios-swift/Paziente/PazienteService.swift` | Requests for patient search, creation and details |
| `src/woa-ios-swift/Networking/APIClient.swift` | Shared HTTPS client and response validation |
| `src/woa-ios-swift/Paziente/Paziente.swift` | Patient response model |
| `src/woa-ios-swift/Localization/Localizable.xcstrings` | Italian labels and messages |

## Common tasks
### Configure the backend URL
Set `WOA_API_BASE_URL` in `src/woa-ios-swift/Resources/Config.xcconfig` to the HTTPS API root. Search sends one free-text value unchanged as the OpenAPI `filter` query parameter, with page 1 and a limit of 25. The API contract does not define additional filter syntax.

### Change patient fields
Update the `Paziente` and `PazienteRequest` fields to match `backend-reference/woa-openapi.json`, then update the form, detail view and String Catalog entries.

## Tests
API request construction and patient decoding tests are in `tests/Paziente/PazienteAPITests.swift`. Run them with `bash scripts/test.sh` on macOS with Xcode installed.
