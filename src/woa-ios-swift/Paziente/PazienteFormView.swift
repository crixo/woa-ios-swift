import SwiftUI

struct PazienteFormView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: PazienteFormViewModel
    @State private var provinces: [LookupProvince] = []
    @State private var lookupErrorMessage: String?
    private let service: PazienteService
    private let onSave: (Paziente) -> Void

    init(service: PazienteService, patient: Paziente? = nil, onSave: @escaping (Paziente) -> Void = { _ in }) {
        self.service = service
        self.onSave = onSave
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
                LookupPicker(
                    title: "paziente.detail.prov",
                    selection: $viewModel.prov,
                    options: provinces,
                        optionValue: { $0.sigla },
                        optionLabel: { $0.descrizione }
                )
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
        }
        .navigationTitle(viewModel.isEditing ? "paziente.form.editTitle" : "paziente.form.title")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("common.save") {
                    Task {
                        if let saved = await viewModel.save() {
                            onSave(saved)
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
                get: { viewModel.errorMessage != nil || lookupErrorMessage != nil },
                set: {
                    if !$0 {
                        viewModel.errorMessage = nil
                        lookupErrorMessage = nil
                    }
                }
            )
        ) {
            Button("common.ok", role: .cancel) {}
        } message: {
            if let errorMessage = viewModel.errorMessage ?? lookupErrorMessage {
                Text(errorMessage)
            }
        }
        .task {
            do {
                provinces = try await service.lookupProvinces()
            } catch {
                AppLogger.patients.error("Province lookup loading failed")
                lookupErrorMessage = String(localized: "paziente.lookup.loadError")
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
