import SwiftUI

struct ConsultoFormView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: ConsultoFormViewModel
    private let onSave: (Consulto) -> Void

    init(
        service: PazienteService,
        consulto: Consulto,
        onSave: @escaping (Consulto) -> Void
    ) {
        _viewModel = State(
            initialValue: ConsultoFormViewModel(service: service, consulto: consulto)
        )
        self.onSave = onSave
    }

    var body: some View {
        Form {
            PatientDateField(
                "consulto.form.data",
                value: $viewModel.data,
                required: viewModel.requiredFields.isRequired(
                    entity: "consulto",
                    field: "data",
                    apiRequired: true,
                    dateField: true
                )
            )
            HStack {
                TextField("consulto.form.problemaIniziale", text: $viewModel.problemaIniziale)
                    .accessibilityIdentifier("consultation.form.initialProblem")
                if viewModel.requiredFields.isRequired(entity: "consulto", field: "problema_iniziale") {
                    Text("*")
                }
            }
        }
        .navigationTitle("consulto.form.editTitle")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("common.save") { Task { await save() } }
                    .accessibilityIdentifier("form.save")
                    .disabled(!viewModel.canSave || viewModel.isSaving)
            }
        }
        .alert("common.error", isPresented: Binding(get: { viewModel.errorMessage != nil }, set: { if !$0 { viewModel.errorMessage = nil } })) {
            Button("common.ok", role: .cancel) {}
        } message: {
            if let errorMessage = viewModel.errorMessage { Text(errorMessage) }
        }
        .task {
            await viewModel.loadRequiredFields()
        }
    }

    private func save() async {
        if let updated = await viewModel.save() {
            onSave(updated)
            dismiss()
        }
    }
}
