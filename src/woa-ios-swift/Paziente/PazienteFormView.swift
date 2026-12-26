import Observation
import SwiftUI
import os

struct PazienteFormView: View {
    @State private var viewModel: PazienteFormViewModel
    private let service: PazienteService

    init(service: PazienteService) {
        self.service = service
        _viewModel = State(initialValue: PazienteFormViewModel(service: service))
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
        .navigationTitle("paziente.form.title")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("common.save") {
                    Task { await viewModel.save() }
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

@MainActor
@Observable
private final class PazienteFormViewModel {
    private let service: PazienteService

    var nome = ""
    var cognome = ""
    private(set) var isSaving = false
    private(set) var createdPatient: Paziente?
    var errorMessage: String?

    var canSave: Bool {
        !nome.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !cognome.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    init(service: PazienteService) {
        self.service = service
    }

    func save() async {
        guard canSave, !isSaving, createdPatient == nil else { return }

        isSaving = true
        errorMessage = nil
        defer { isSaving = false }

        let nome = nome.trimmingCharacters(in: .whitespacesAndNewlines)
        let cognome = cognome.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            createdPatient = try await service.create(nome: nome, cognome: cognome)
            AppLogger.patients.info("Patient created")
        } catch {
            AppLogger.patients.error("Patient creation failed")
            errorMessage = String(localized: "paziente.form.saveError")
        }
    }
}
