import Foundation
import Observation
import os

@MainActor
@Observable
final class ConsultoFormViewModel {
    private let service: PazienteService
    private let consulto: Consulto

    var data: String?
    var problemaIniziale: String
    var requiredFields = RequiredFieldsConfiguration()
    private(set) var isSaving = false
    var errorMessage: String?

    var canSave: Bool {
        (!requiredFields.isRequired(
            entity: "consulto",
            field: "data",
            apiRequired: true,
            dateField: true
        ) || data.flatMap { PatientDate.parse($0) } != nil)
            && (!requiredFields.isRequired(entity: "consulto", field: "problema_iniziale")
                || !problemaIniziale.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
    }

    init(service: PazienteService, consulto: Consulto) {
        self.service = service
        self.consulto = consulto
        data = consulto.data
        problemaIniziale = consulto.problemaIniziale ?? ""
    }

    func loadRequiredFields() async {
        do {
            requiredFields = try await service.requiredFields()
            AppLogger.patients.info("Required field configuration loaded")
        } catch {
            AppLogger.patients.error("Required field configuration loading failed")
            errorMessage = String(localized: "consulto.form.requiredFieldsLoadError")
        }
    }

    func save() async -> Consulto? {
        guard canSave, !isSaving else { return nil }
        guard let data, PatientDate.parse(data) != nil else {
            AppLogger.patients.error("Cannot save consultation with an invalid date")
            return nil
        }

        isSaving = true
        defer { isSaving = false }
        do {
            let updated = try await service.updateConsulto(
                patientId: consulto.patientId,
                consultoId: consulto.id,
                data: data,
                problemaIniziale: problemaIniziale.isEmpty ? nil : problemaIniziale
            )
            AppLogger.patients.info("Consultation updated")
            return updated
        } catch {
            AppLogger.patients.error("Consultation update failed")
            errorMessage = String(localized: "consulto.form.saveError")
            return nil
        }
    }
}
