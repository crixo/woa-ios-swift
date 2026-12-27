---
name: add-api-endpoint
description: Add or change a call from woa-ios-swift to the Node.js backend REST API, based on the OpenAPI definition. Use for endpoints, requests, responses or API models.
---

# Add a backend call

Use this inside the `implement-feature` workflow.

1. Find the operation in `backend-reference/`. Note method, path, parameters, authentication, schemas and error statuses. If it is not there, stop and ask.
2. Reuse the client in `Networking/`. If none exists, create one small client with a single generic send function.
3. Add `Codable` types in the entity folder, one file each.
4. Add one function to the entity's service.
5. Handle errors and log the outcome without sensitive data.
6. Test decoding and the success path with a fake, using sample JSON that follows the schema.
7. Note the endpoint in the feature document.
8. Do not use */graph endpoints defined within the woa-openapi specification unless explicitly required by the feature you are implementing.

## Example

Adapt to the existing client. `PazienteService.swift`:

```swift
struct PazienteService {
    let client: APIClient

    func fetchPazienti() async throws -> [Paziente] {
        try await client.get("/pazienti")
    }
}
```

`/pazienti` is illustrative. Use only paths from the OpenAPI definition.
