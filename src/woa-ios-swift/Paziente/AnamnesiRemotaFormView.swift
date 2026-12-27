import Foundation
import SwiftUI
import os

struct AnamnesiRemotaFormView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var includeDate = false
    @State private var data = Date()
    @State private var tipo = ""
    @State private var descrizione = ""
    @State private var isSaving = false
    @State private var errorMessage: String?

    let service: PazienteService
    let patientID: Int
    let onSave: (AnamnesiRemota) -> Void

    private var canSave: Bool {
        guard let value = Int(tipo) else { return false }
        return value > 0
    }

    var body: some View {
        Form {
            TextField("paziente.anamnesiRemota.tipo", text: $tipo)
                .keyboardType(.numberPad)
            TextField("paziente.anamnesiRemota.descrizione", text: $descrizione)
            Toggle("paziente.anamnesiRemota.includeDate", isOn: $includeDate)
            if includeDate {
                DatePicker("paziente.anamnesiRemota.data", selection: $data)
            }
        }
        .navigationTitle("paziente.anamnesiRemota.addTitle")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("common.cancel") { dismiss() }
            }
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
    }

    private func save() async {
        guard !isSaving, let tipoValue = Int(tipo), tipoValue > 0 else { return }
        isSaving = true
        defer { isSaving = false }
        AppLogger.patients.info("Creating remote anamnesis")
        do {
            let saved = try await service.createAnamnesiRemota(
                patientId: patientID,
                data: includeDate ? ISO8601DateFormatter().string(from: data) : nil,
                tipo: tipoValue,
                descrizione: descrizione.isEmpty ? nil : descrizione
            )
            onSave(saved)
            AppLogger.patients.info("Remote anamnesis created")
            dismiss()
        } catch {
            AppLogger.patients.error("Remote anamnesis creation failed")
            errorMessage = String(localized: "consulto.form.saveError")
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
