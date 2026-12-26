---
name: Architecture and Xcode project
description: Feature-based folders under src and keeping the Xcode project valid
applyTo: "woa-ios-swift/src/**,src/**"
---

# Folder structure

The app is mostly CRUD. The root of the app source folder is grouped by **entity**, plus a few shared features:

```
App/              Entry point and root navigation
Paziente/         Everything about patients: list, search, add, edit, model, service
<AltraEntita>/    One folder per entity
Authentication/   Functional feature that is not an entity
Networking/       Shared REST client
DesignSystem/     All appearance settings
Localization/     String Catalog with all UI labels
Logging/          Logger definitions
```

## Entity folders
- Name each one after the entity in the OpenAPI paths in `backend-reference/`, in Italian and singular: path `/pazienti` gives `Paziente/`.
- Never translate an entity name into English, and never invent one. If the paths do not make it clear, ask.
- Keep the whole entity together, from views to view models, model and service.
- Type names are the Italian entity plus an English role: `Paziente`, `PazienteListView`, `PazienteFormView`, `PazienteFormViewModel`, `PazienteService`.
- Use one form view for both add and edit unless they really differ.
- A nested path such as `/pazienti/{id}/visite` belongs to the child entity (`Visita/`).

## General rules
- Never create `Models/`, `Views/`, `ViewModels/` or `Services/` at the root.
- Inside a folder, add such subfolders only when it has enough files to need them.
- Code used by one entity stays in its folder. Move it out only when a second one needs it.

## Pattern
- A view holds layout and UI state.
- Add a view model only when the screen loads data or has logic worth testing.
- Do not add coordinators, repositories, use cases or dependency injection frameworks.
- To make something testable, pass it through the initializer. Add a protocol only if a test needs a fake.

# Xcode compatibility

After adding, moving, renaming or deleting a file:

1. Open `project.pbxproj` and check how the target includes files.
2. If it uses `PBXFileSystemSynchronizedRootGroup`, files in that folder are picked up automatically. Do not add entries.
3. Otherwise, update `PBXFileReference`, `PBXBuildFile`, `PBXGroup` and the correct build phase. Use unique 24-character hex IDs.
4. Check target membership: app code in the app target, tests in the test target.
5. Build to prove the project still opens and compiles.

Do not change signing, bundle identifiers, team, deployment target or build settings unless asked.
Commit `Package.resolved`. Never commit `xcuserdata/` or `DerivedData/`.
