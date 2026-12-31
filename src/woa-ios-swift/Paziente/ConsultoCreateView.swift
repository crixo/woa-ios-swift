import Foundation
import SwiftUI
import os

struct ConsultoCreateView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var data = Date()
    @State private var problemaIniziale = ""
    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var requiredFields = RequiredFieldsConfiguration()

    let service: PazienteService
    let patientID: Int
    let onSave: (Consulto) -> Void

    var body: some View {
        Form {
            HStack {
                DatePicker("consulto.form.data", selection: $data, displayedComponents: .date)
                if requiredFields.isRequired(entity: "consulto", field: "data", apiRequired: true, dateField: true) {
                    Text("*")
                }
            }
            HStack {
                TextField("consulto.form.problemaIniziale", text: $problemaIniziale)
                if requiredFields.isRequired(entity: "consulto", field: "problema_iniziale") {
                    Text("*")
                }
            }
        }
        .navigationTitle("consulto.form.addTitle")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("common.save") { Task { await save() } }
                    .disabled(isSaving || !canSave)
            }
        }
        .alert("common.error", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
            Button("common.ok", role: .cancel) {}
        } message: {
            if let errorMessage { Text(errorMessage) }
        }
        .task {
            await loadRequiredFields()
        }
    }

    private var canSave: Bool {
        (!requiredFields.isRequired(entity: "consulto", field: "data", apiRequired: true, dateField: true)
            || PatientDate.parse(ISO8601DateFormatter().string(from: data)) != nil)
            && (!requiredFields.isRequired(entity: "consulto", field: "problema_iniziale")
                || !problemaIniziale.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
    }

    private func loadRequiredFields() async {
        do {
            requiredFields = try await service.requiredFields()
            AppLogger.patients.info("Required field configuration loaded")
        } catch {
            AppLogger.patients.error("Required field configuration loading failed")
            errorMessage = String(localized: "consulto.form.requiredFieldsLoadError")
        }
    }

    private func save() async {
        guard !isSaving, canSave else { return }
        isSaving = true
        defer { isSaving = false }
        AppLogger.patients.info("Creating consultation")
        do {
            let saved = try await service.createConsulto(
                patientId: patientID,
                data: ISO8601DateFormatter().string(from: data),
                problemaIniziale: problemaIniziale.isEmpty ? nil : problemaIniziale
            )
            onSave(saved)
            AppLogger.patients.info("Consultation created")
            dismiss()
        } catch {
            AppLogger.patients.error("Consultation creation failed")
            errorMessage = String(localized: "consulto.form.saveError")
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
