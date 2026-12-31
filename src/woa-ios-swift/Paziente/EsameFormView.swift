import SwiftUI

struct EsameFormView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: EsameFormViewModel
    private let onSave: (Esame) -> Void

    init(
        service: PazienteService,
        graph: ConsultoGraph,
        esame: Esame?,
        onSave: @escaping (Esame) -> Void
    ) {
        _viewModel = State(
            initialValue: EsameFormViewModel(service: service, graph: graph, esame: esame)
        )
        self.onSave = onSave
    }

    var body: some View {
        Form {
            PatientDateField(
                "consulto.esame.data",
                value: $viewModel.data,
                required: viewModel.requiredFields.isRequired(
                    entity: "esame",
                    field: "data",
                    dateField: true
                )
            )
            HStack {
                TextField("consulto.esame.descrizione", text: $viewModel.descrizione)
                if viewModel.requiredFields.isRequired(entity: "esame", field: "descrizione") {
                    Text("*")
                }
            }
            LookupPicker(
                title: "consulto.esame.tipo",
                selection: $viewModel.tipo,
                options: viewModel.lookupOptions,
                optionValue: { String($0.id) },
                optionLabel: { $0.descrizione },
                required: viewModel.requiredFields.isRequired(
                    entity: "esame",
                    field: "tipo",
                    apiRequired: true
                )
            )
        }
        .navigationTitle(
            viewModel.isEditing ? "consulto.esame.editTitle" : "consulto.esame.addTitle"
        )
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("common.save") { Task { await save() } }
                    .disabled(!viewModel.canSave || viewModel.isSaving)
            }
        }
        .alert("common.error", isPresented: Binding(get: { viewModel.errorMessage != nil }, set: { if !$0 { viewModel.errorMessage = nil } })) {
            Button("common.ok", role: .cancel) {}
        } message: { if let errorMessage = viewModel.errorMessage { Text(errorMessage) } }
        .task {
            await viewModel.load()
        }
    }

    private func save() async {
        if let saved = await viewModel.save() {
            onSave(saved)
            dismiss()
        }
    }
}
