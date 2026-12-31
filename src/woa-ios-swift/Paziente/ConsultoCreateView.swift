import SwiftUI

struct ConsultoCreateView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: ConsultoCreateViewModel
    let onSave: (Consulto) -> Void

    init(
        service: PazienteService,
        patientID: Int,
        onSave: @escaping (Consulto) -> Void
    ) {
        _viewModel = State(
            initialValue: ConsultoCreateViewModel(service: service, patientID: patientID)
        )
        self.onSave = onSave
    }

    var body: some View {
        Form {
            HStack {
                DatePicker("consulto.form.data", selection: $viewModel.data, displayedComponents: .date)
                if viewModel.requiredFields.isRequired(
                    entity: "consulto",
                    field: "data",
                    apiRequired: true,
                    dateField: true
                ) {
                    Text("*")
                }
            }
            HStack {
                TextField("consulto.form.problemaIniziale", text: $viewModel.problemaIniziale)
                if viewModel.requiredFields.isRequired(entity: "consulto", field: "problema_iniziale") {
                    Text("*")
                }
            }
        }
        .navigationTitle("consulto.form.addTitle")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("common.save") { Task { await save() } }
                    .disabled(viewModel.isSaving || !viewModel.canSave)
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
        if let saved = await viewModel.save() {
            onSave(saved)
            dismiss()
        }
    }
}

#Preview {
    NavigationStack {
        ConsultoCreateView(
            service: PazienteService(
                client: APIClient(baseURL: "http://localhost:8787"),
                auth: GoogleAuthService()
            ),
            patientID: 1,
            onSave: { _ in }
        )
    }
}
