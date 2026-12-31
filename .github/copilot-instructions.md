# woa-ios-swift

iOS app written in Swift and SwiftUI. It consumes REST APIs from a Node.js backend kept in a separate repo, opened in the same VS Code multi-root workspace.

These rules apply to `woa-ios-swift`. Do not edit the backend repo unless the user asks.

## Repository layout

```
woa-ios-swift/
  .github/            AI assistant files
  README.md           Overview and links to docs/
  scripts/            Build, GitHub release, iPhone deploy, test scripts
  src/                App source and Xcode project
  tests/              Tests
  backend-reference/  OpenAPI definition and backend notes
  docs/               One document per feature
```

## Principles

The maintainer is new to Swift. When two solutions work, pick the one that is easier to read.

- **Simple:** no speculative abstractions, generics, protocols or layers. Add one only when a second real use or a test needs it.
- **DRY:** search for existing code before writing new code. Extract duplication into one shared place.
- **Focused:** change only what the task needs. Suggest unrelated refactors, do not apply them.
- **Consistent:** copy the style and patterns of the nearest existing code.
- **Native first:** prefer Apple frameworks. Ask before adding any dependency, and use Swift Package Manager only.
- **Compatible:** never raise the minimum iOS deployment target, and never use newer APIs without `if #available` and a reason.

## Always

- The app is mostly CRUD: group code by entity, one root folder each (for example `Paziente/`), with the Italian name used in the OpenAPI paths.
- Every UI label is a localization key with its text in the String Catalog. Italian is the default language. No hard-coded UI text.
- Never ignore an error silently. No force-unwrap (`!`), `try!` or `as!` without a comment explaining why it is safe.
- Log key operations through the app logger. Never log secrets or personal data.
- Never put secrets in tracked files. Use a local file listed in `.gitignore`, and commit only an `.example` file with placeholder values.
- Keep the Xcode project in sync with every file change.

## Workflow

For every feature or change, follow the `implement-feature` skill:
understand → analyze → implement → test → document → update scripts → verify.

Tests and docs are part of the change unless the user excludes them.

When screen behavior or tests change, review `docs/testing.md` and update its
coverage report if affected. Use the `test-coverage` agent when available, or
perform the review directly; do not assume the agent runs automatically.

If a requirement is ambiguous, ask one short question before coding.

## Chat output

- Be brief. Do not restate the request or paste unchanged code.
- Finish with: what changed, how it was verified, and any manual step for the user.
- Explain a Swift concept only when it is needed to maintain the change, in one or two sentences.

## AI-coding assistant environment
- When you run on Windows:
  - Do not use python while running the AI-coding assistant, try node instead if needed.
  - Do not ask or try to run Xcode-specific commands on Windows such as build or test.
  - Do not try to execute any macOS or Xcode-specific commands on Windows.

