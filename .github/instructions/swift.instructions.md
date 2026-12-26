---
name: Swift
description: Swift coding style, file organisation, error handling, concurrency and logging
applyTo: "woa-ios-swift/**/*.swift,src/**/*.swift,tests/**/*.swift"
---

# Swift rules

## Files
- One file per type or code object that is not `private` or `fileprivate`. The file name matches the type: `LoginViewModel.swift`.
- Extensions on types you do not own go in `TypeName+Purpose.swift`.
- Private helpers stay in the file that uses them.

## Style
- Follow the Swift API Design Guidelines: `UpperCamelCase` types, `lowerCamelCase` members, descriptive names, no abbreviations.
- Prefer `struct` over `class`, and `let` over `var`. Use `class` only when shared, mutable identity is needed. Mark classes `final`.
- Use the most restrictive access level that works.
- Use `guard` for early exits. Keep functions short, with one job.
- Avoid singletons, custom operators, custom property wrappers and clever one-liners.
- Comment *why*, not *what*. Add `///` to shared types and non-obvious functions.

## Optionals
- Use `if let`, `guard let` or `??`.
- Use `??` only when the default is truly correct, never to hide a failure.

## Errors
- Use `throws`. Define a small `enum` per feature that conforms to `LocalizedError`.
- Every `catch` must log the error, then either show it to the user or rethrow it.
- No empty `catch`. No `try?` unless failure is expected, with a comment saying why.
- Do not use `fatalError` for recoverable problems.

## Concurrency
- Use `async`/`await`. No new completion handlers, and no Combine unless the code already uses it.
- Mark UI state holders `@MainActor`.
- Avoid `Task.detached`, `DispatchQueue` and `@unchecked Sendable`.
- Fix concurrency warnings properly. Do not change the project's Swift language version.

## Logging
- Use `os.Logger` through one shared definition in `Logging/`, with one category per feature. No `print`.
- Log the start, success and failure of key operations: app lifecycle, sign-in, network calls, data writes.
- Levels: `debug` for detail, `info` for normal events, `error` for failures.
- Mark sensitive values `privacy: .private`. Never log tokens, passwords or request bodies with personal data.
