import SwiftUI

struct TrattamentoFormView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: TrattamentoFormViewModel
    private let onSave: (Trattamento) -> Void

    init(
        service: PazienteService,
        graph: ConsultoGraph,
        trattamento: Trattamento?,
        onSave: @escaping (Trattamento) -> Void
    ) {
        _viewModel = State(
            initialValue: TrattamentoFormViewModel(
                service: service,
                graph: graph,
                trattamento: trattamento
            )
        )
        self.onSave = onSave
    }

    var body: some View {
        Form {
            PatientDateField(
                "consulto.trattamento.data",
                value: $viewModel.data,
                required: viewModel.requiredFields.isRequired(
                    entity: "trattamento",
                    field: "data",
                    dateField: true
                )
            )
            HStack {
                TextField("consulto.trattamento.descrizione", text: $viewModel.descrizione)
                if viewModel.requiredFields.isRequired(entity: "trattamento", field: "descrizione") {
                    Text("*")
                }
            }
        }
        .navigationTitle(
            viewModel.isEditing
                ? "consulto.trattamento.editTitle"
                : "consulto.trattamento.addTitle"
        )
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("common.save") { Task { await save() } }
                    .disabled(!viewModel.canSave || viewModel.isSaving)
            }
        }
        .alert(
            "common.error",
            isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            )
        ) {
            Button("common.ok", role: .cancel) {}
        } message: {
            if let errorMessage = viewModel.errorMessage { Text(errorMessage) }
        }
        .task {
            await viewModel.loadRequiredFields()
        }
    }

    private func save() async {
        if let saved = await viewModel.save() {
            onSave(saved)
            dismiss()
        }
    }
}
