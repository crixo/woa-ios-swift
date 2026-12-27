import Foundation
import SwiftUI
import os

struct ConsultoCreateView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var data = Date()
    @State private var problemaIniziale = ""
    @State private var isSaving = false
    @State private var errorMessage: String?

    let service: PazienteService
    let patientID: Int
    let onSave: (Consulto) -> Void

    var body: some View {
        Form {
            DatePicker("consulto.form.data", selection: $data)
            TextField("consulto.form.problemaIniziale", text: $problemaIniziale)
        }
        .navigationTitle("consulto.form.addTitle")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("common.cancel") { dismiss() }
            }
            ToolbarItem(placement: .primaryAction) {
                Button("common.save") { Task { await save() } }
                    .disabled(isSaving)
            }
        }
        .alert("common.error", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
            Button("common.ok", role: .cancel) {}
        } message: {
            if let errorMessage { Text(errorMessage) }
        }
    }

    private func save() async {
        guard !isSaving else { return }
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
