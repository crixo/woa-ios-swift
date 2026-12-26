---
name: SwiftUI and Design System
description: SwiftUI view rules and separation of appearance through the Design System
applyTo: "woa-ios-swift/src/**/*.swift,src/**/*.swift"
---

# SwiftUI

- Keep views small. Extract a subview when `body` is hard to read or a block repeats.
- No networking, persistence or business logic inside `body`.
- State: `@State` for local values, `@Binding` to edit a parent's value, `@Environment` for app-wide values.
- Observable models: check the deployment target. iOS 17+ uses `@Observable`. Older targets use `ObservableObject` with `@StateObject`. Keep to whichever the project already uses.
- Use `NavigationStack` if the target allows (iOS 16+).
- Load data with `.task`, and show loading, empty, error and content states.
- Add a `#Preview` to each screen and reusable component.
- Use `Button` for actions, add accessibility labels to icon-only controls, and support Dynamic Type.
- Put user-facing text in the project's localization mechanism if it has one.

# Design System

Changing the app's look must require edits in `DesignSystem/` only.

| Need | Where (one file per type) |
| --- | --- |
| Colors | `AppColors`, backed by asset catalog colors with light and dark values |
| Fonts | `AppFonts`, based on Dynamic Type text styles |
| Paddings and margins | `AppSpacing` |
| Corner radius, sizes, layout widths | `AppLayout` |
| Repeated appearance | A `ButtonStyle`, `ViewModifier` or reusable component |

In views outside `DesignSystem/`:

- No color, font or numeric literals for appearance. `0` is allowed.
- Use tokens: `.padding(AppSpacing.medium)`, `.foregroundStyle(AppColors.textPrimary)`.
- Name tokens by role (`textPrimary`, `danger`), not by value (`blue`, `gray12`).
- Reuse an existing token before adding one.
