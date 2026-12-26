---
name: Localization
description: UI labels as key-value pairs in a String Catalog, with Italian as default language
applyTo: "woa-ios-swift/src/**/*.swift,woa-ios-swift/src/**/*.xcstrings,src/**/*.swift,src/**/*.xcstrings"
---

# UI labels

- All user-facing text is a key with its value in one String Catalog, `Localization/Localizable.xcstrings`. This includes titles, buttons, placeholders, alerts, empty states, errors and accessibility labels.
- Italian (`it`) is the source and default language. Every key has an Italian value.
- Do not add other languages unless asked.

## Keys
- Format: `area.screen.element`, lowercase first letter, for example `paziente.list.title` or `paziente.form.nome`.
- Text shared by several screens uses `common.`: `common.save`, `common.cancel`. Reuse it.

## In code
- SwiftUI literals are looked up automatically: `Text("paziente.list.title")`, `Button("common.save") { save() }`.
- A `String` variable is shown as it is. Build it with `String(localized: "paziente.list.loadError")`, including `errorDescription` in errors.
- Never show raw system or backend error text to the user. Log it and show a localized message.
- Do not join translated fragments. Use one key with a placeholder.
- Log messages and code comments are not localized; keep them in English.

## Project setup
- The catalog needs Xcode 15 or later. If the project already uses `.strings` files, keep them and tell the user.
- The project development language must be `it` (`developmentRegion` and `knownRegions` in `project.pbxproj`). This setting change is allowed.
