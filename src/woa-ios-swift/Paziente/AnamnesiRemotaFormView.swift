import SwiftUI

struct AnamnesiRemotaFormView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: AnamnesiRemotaFormViewModel
    private let onSave: (AnamnesiRemota) -> Void

    init(
        service: PazienteService,
        patientID: Int,
        anamnesi: AnamnesiRemota? = nil,
        onSave: @escaping (AnamnesiRemota) -> Void
    ) {
        _viewModel = State(
            initialValue: AnamnesiRemotaFormViewModel(
                service: service,
                patientID: patientID,
                anamnesi: anamnesi
            )
        )
        self.onSave = onSave
    }

    var body: some View {
        Form {
            LookupPicker(
                title: "paziente.anamnesiRemota.tipo",
                selection: $viewModel.tipo,
                options: viewModel.lookupOptions,
                optionValue: { String($0.id) },
                optionLabel: { $0.descrizione },
                required: viewModel.requiredFields.isRequired(
                    entity: "anamnesi_remota",
                    field: "tipo",
                    apiRequired: true
                )
            )
            HStack {
                TextField("paziente.anamnesiRemota.descrizione", text: $viewModel.descrizione)
                if viewModel.requiredFields.isRequired(entity: "anamnesi_remota", field: "descrizione") {
                    Text("*")
                }
            }
            PatientDateField(
                "paziente.anamnesiRemota.data",
                value: $viewModel.data,
                required: viewModel.requiredFields.isRequired(
                    entity: "anamnesi_remota",
                    field: "data",
                    dateField: true
                )
            )
            if viewModel.clearsSavedDate {
                Text("paziente.anamnesiRemota.cannotClearDate")
            }
        }
        .navigationTitle(
            viewModel.isEditing
                ? "paziente.anamnesiRemota.editTitle"
                : "paziente.anamnesiRemota.addTitle"
        )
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

#Preview {
    NavigationStack {
        AnamnesiRemotaFormView(
            service: PazienteService(
                client: APIClient(baseURL: "http://localhost:8787"),
                auth: GoogleAuthService()
            ),
            patientID: 1,
            onSave: { _ in }
        )
    }
}
