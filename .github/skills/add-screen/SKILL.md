---
name: add-screen
description: Create a new SwiftUI screen or feature folder in woa-ios-swift with Design System styling. Use when adding a screen, page, view or new app feature.
---

# Add a screen

Use this inside the `implement-feature` workflow.

1. Use the existing entity folder (`Paziente/`), or create one named after the entity in the OpenAPI paths (never `Views`).
2. Create `<Name>View.swift`. Add `<Name>ViewModel.swift` only if it loads data or has logic.
3. Take all appearance from `DesignSystem/`. Add missing tokens there first.
4. Connect it to the existing navigation.
5. Add every label as a key with its Italian value in `Localizable.xcstrings`.
6. Add a `#Preview`.
7. Add the files to the Xcode target if required.

## Example

For iOS 17+. On older targets use `ObservableObject`, `@Published` and `@StateObject`.
`PazienteService` is the entity's type that calls the backend.

`PazienteListViewModel.swift`

```swift
import Observation
import os

@MainActor
@Observable
final class PazienteListViewModel {
    private(set) var pazienti: [Paziente] = []
    private(set) var errorMessage: String?
    private let service: PazienteService

    init(service: PazienteService) {
        self.service = service
    }

    func load() async {
        errorMessage = nil
        do {
            pazienti = try await service.fetchPazienti()
        } catch {
            AppLogger.paziente.error("Loading pazienti failed: \(error.localizedDescription)")
            errorMessage = String(localized: "paziente.list.loadError")
        }
    }
}
```

`PazienteListView.swift`

```swift
import SwiftUI

struct PazienteListView: View {
    @State private var viewModel: PazienteListViewModel

    init(viewModel: PazienteListViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        List(viewModel.pazienti) { paziente in
            Text(paziente.nome)
                .font(AppFonts.body)
        }
        .navigationTitle("paziente.list.title")
        .overlay {
            if let message = viewModel.errorMessage {
                Text(message)
                    .foregroundStyle(AppColors.danger)
                    .padding(AppSpacing.medium)
            }
        }
        .task { await viewModel.load() }
    }
}
```

Italian values for the catalog:

| Key | it |
| --- | --- |
| `paziente.list.title` | Pazienti |
| `paziente.list.loadError` | Impossibile caricare i pazienti. |

A real screen also needs loading and empty states.
