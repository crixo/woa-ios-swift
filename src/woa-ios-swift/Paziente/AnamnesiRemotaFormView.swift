import Foundation
import SwiftUI
import os

struct AnamnesiRemotaFormView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var data: String?
    @State private var tipo: String
    @State private var descrizione: String
    @State private var lookupOptions: [LookupWithId] = []
    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var requiredFields = RequiredFieldsConfiguration()

    private let service: PazienteService
    private let patientID: Int
    private let anamnesi: AnamnesiRemota?
    private let onSave: (AnamnesiRemota) -> Void

    init(
        service: PazienteService,
        patientID: Int,
        anamnesi: AnamnesiRemota? = nil,
        onSave: @escaping (AnamnesiRemota) -> Void
    ) {
        self.service = service
        self.patientID = patientID
        self.anamnesi = anamnesi
        self.onSave = onSave
        _data = State(initialValue: anamnesi?.data)
        _tipo = State(initialValue: anamnesi.map { String($0.tipo) } ?? "")
        _descrizione = State(initialValue: anamnesi?.descrizione ?? "")
    }

    private var clearsSavedDate: Bool {
        anamnesi?.data != nil && data == nil
    }

    private var canSave: Bool {
        guard let value = Int(tipo) else { return false }
        return (!requiredFields.isRequired(entity: "anamnesi_remota", field: "tipo", apiRequired: true)
            || value > 0)
            && (!requiredFields.isRequired(entity: "anamnesi_remota", field: "descrizione")
                || !descrizione.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && (!requiredFields.isRequired(entity: "anamnesi_remota", field: "data", dateField: true)
                || data.flatMap { PatientDate.parse($0) } != nil)
            && !clearsSavedDate
            && (data == nil || data.flatMap { PatientDate.parse($0) } != nil)
    }

    var body: some View {
        Form {
            LookupPicker(
                title: "paziente.anamnesiRemota.tipo",
                selection: $tipo,
                options: lookupOptions,
                optionValue: { String($0.id) },
                optionLabel: { $0.descrizione },
                required: requiredFields.isRequired(entity: "anamnesi_remota", field: "tipo", apiRequired: true)
            )
            HStack {
                TextField("paziente.anamnesiRemota.descrizione", text: $descrizione)
                if requiredFields.isRequired(entity: "anamnesi_remota", field: "descrizione") {
                    Text("*")
                }
            }
            PatientDateField(
                "paziente.anamnesiRemota.data",
                value: $data,
                required: requiredFields.isRequired(entity: "anamnesi_remota", field: "data", dateField: true)
            )
            if clearsSavedDate {
                Text("paziente.anamnesiRemota.cannotClearDate")
            }
        }
        .navigationTitle(anamnesi == nil ? "paziente.anamnesiRemota.addTitle" : "paziente.anamnesiRemota.editTitle")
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
            do {
                lookupOptions = try await service.lookupAnamnesi()
            } catch {
                AppLogger.patients.error("Remote anamnesis lookup loading failed")
                errorMessage = String(localized: "paziente.lookup.loadError")
            }
            do {
                requiredFields = try await service.requiredFields()
                AppLogger.patients.info("Required field configuration loaded")
            } catch {
                AppLogger.patients.error("Required field configuration loading failed")
                errorMessage = String(localized: "paziente.form.requiredFieldsLoadError")
            }
        }
    }

    private func save() async {
        guard !isSaving, canSave, let tipoValue = Int(tipo) else { return }
        isSaving = true
        defer { isSaving = false }
        AppLogger.patients.info("Saving remote anamnesis")
        do {
            let saved: AnamnesiRemota
            if let anamnesi {
                saved = try await service.updateAnamnesiRemota(
                    patientId: patientID,
                    anamnesiId: anamnesi.id,
                    data: data == anamnesi.data ? nil : data,
                    tipo: tipoValue,
                    descrizione: descrizione.isEmpty && anamnesi.descrizione == nil ? nil : descrizione
                )
            } else {
                saved = try await service.createAnamnesiRemota(
                    patientId: patientID,
                    data: data,
                    tipo: tipoValue,
                    descrizione: descrizione.isEmpty ? nil : descrizione
                )
            }
            onSave(saved)
            AppLogger.patients.info("Remote anamnesis saved")
            dismiss()
        } catch {
            AppLogger.patients.error("Remote anamnesis save failed")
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
