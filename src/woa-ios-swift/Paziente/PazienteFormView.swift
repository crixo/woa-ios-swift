import SwiftUI

struct PazienteFormView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: PazienteFormViewModel
    private let service: PazienteService
    private let onUpdate: (Paziente) -> Void

    init(service: PazienteService, patient: Paziente? = nil, onUpdate: @escaping (Paziente) -> Void = { _ in }) {
        self.service = service
        self.onUpdate = onUpdate
        _viewModel = State(initialValue: PazienteFormViewModel(service: service, patient: patient))
    }

    var body: some View {
        Form {
            Section("paziente.form.requiredFields") {
                TextField("paziente.form.nome", text: $viewModel.nome)
                    .textContentType(.givenName)
                    .textInputAutocapitalization(.words)
                TextField("paziente.form.cognome", text: $viewModel.cognome)
                    .textContentType(.familyName)
                    .textInputAutocapitalization(.words)
            }

            Section("paziente.detail.properties") {
                PatientDateField("paziente.detail.dataNascita", value: $viewModel.dataNascita, dateOnly: true)
                TextField("paziente.detail.professione", text: $viewModel.professione)
                TextField("paziente.detail.indirizzo", text: $viewModel.indirizzo)
                TextField("paziente.detail.citta", text: $viewModel.citta)
                TextField("paziente.detail.prov", text: $viewModel.prov)
                    .textInputAutocapitalization(.characters)
                TextField("paziente.detail.cap", text: $viewModel.cap)
                    .keyboardType(.numberPad)
                TextField("paziente.detail.telefono", text: $viewModel.telefono)
                    .keyboardType(.phonePad)
                TextField("paziente.detail.cellulare", text: $viewModel.cellulare)
                    .keyboardType(.phonePad)
                TextField("paziente.detail.email", text: $viewModel.email)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }

            if viewModel.clearsUnsupportedField {
                Text("paziente.form.cannotClear")
            }

            if let createdPatient = viewModel.createdPatient {
                Section {
                    Text("paziente.form.created")
                    NavigationLink("paziente.form.viewCreatedPatient") {
                        PazienteDetailView(
                            service: service,
                            patientID: createdPatient.id
                        )
                    }
                }
            }
        }
        .navigationTitle(viewModel.isEditing ? "paziente.form.editTitle" : "paziente.form.title")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("common.save") {
                    Task {
                        if let updated = await viewModel.save(), viewModel.isEditing {
                            onUpdate(updated)
                            dismiss()
                        }
                    }
                }
                .disabled(!viewModel.canSave || viewModel.isSaving || viewModel.createdPatient != nil)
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
            if let errorMessage = viewModel.errorMessage {
                Text(errorMessage)
            }
        }
    }
}

#Preview {
    NavigationStack {
        PazienteFormView(
            service: PazienteService(
                client: APIClient(baseURL: "http://localhost:8787"),
                auth: GoogleAuthService()
            )
        )
    }
}
