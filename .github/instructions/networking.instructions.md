---
name: Backend REST calls
description: REST calls to the Node.js backend, OpenAPI contract, configuration and secure storage
applyTo: "woa-ios-swift/src/**/*.swift,src/**/*.swift"
---

# Backend access

Apply these rules when the code calls the backend or handles credentials.

- The OpenAPI definition in `backend-reference/` is the contract. Never invent paths, fields or status codes. If something is missing or contradicts the backend, stop and tell the user.
- All HTTP goes through one shared client in `Networking/`, built on `URLSession` with `async`/`await`. Views never call `URLSession`.
- Request and response types are `Codable` structs that match the schema, including which fields are optional.
- Check the HTTP status before decoding. Turn network, status and decoding failures into typed errors.
- The base URL comes from configuration, not from string literals spread through the code.
- Use HTTPS, unless running in a local development environment. Do not disable App Transport Security.
- Store tokens and credentials in the Keychain, never in `UserDefaults` or files.
- A secret built into an app can be extracted. Real server secrets belong in the backend.
