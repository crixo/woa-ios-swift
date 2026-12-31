import Foundation
import Observation
import os

@MainActor
@Observable
final class AnamnesiRemotaFormViewModel {
    private let service: PazienteService
    private let patientID: Int
    private let anamnesi: AnamnesiRemota?

    var data: String?
    var tipo: String
    var descrizione: String
    var lookupOptions: [LookupWithId] = []
    var requiredFields = RequiredFieldsConfiguration()
    private(set) var isSaving = false
    var errorMessage: String?

    var isEditing: Bool { anamnesi != nil }

    var clearsSavedDate: Bool {
        anamnesi?.data != nil && data == nil
    }

    var canSave: Bool {
        guard let value = Int(tipo) else { return false }
        return (!requiredFields.isRequired(
            entity: "anamnesi_remota",
            field: "tipo",
            apiRequired: true
        ) || value > 0)
            && (!requiredFields.isRequired(entity: "anamnesi_remota", field: "descrizione")
                || !descrizione.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && (!requiredFields.isRequired(
                entity: "anamnesi_remota",
                field: "data",
                dateField: true
            ) || data.flatMap { PatientDate.parse($0) } != nil)
            && !clearsSavedDate
            && (data == nil || data.flatMap { PatientDate.parse($0) } != nil)
    }

    init(
        service: PazienteService,
        patientID: Int,
        anamnesi: AnamnesiRemota? = nil
    ) {
        self.service = service
        self.patientID = patientID
        self.anamnesi = anamnesi
        data = anamnesi?.data
        tipo = anamnesi.map { String($0.tipo) } ?? ""
        descrizione = anamnesi?.descrizione ?? ""
    }

    func load() async {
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

    func save() async -> AnamnesiRemota? {
        guard !isSaving, canSave, let tipoValue = Int(tipo) else { return nil }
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
                    descrizione: descrizione.isEmpty && anamnesi.descrizione == nil
                        ? nil
                        : descrizione
                )
            } else {
                saved = try await service.createAnamnesiRemota(
                    patientId: patientID,
                    data: data,
                    tipo: tipoValue,
                    descrizione: descrizione.isEmpty ? nil : descrizione
                )
            }
            AppLogger.patients.info("Remote anamnesis saved")
            return saved
        } catch {
            AppLogger.patients.error("Remote anamnesis save failed")
            errorMessage = String(localized: "consulto.form.saveError")
            return nil
        }
    }
}
