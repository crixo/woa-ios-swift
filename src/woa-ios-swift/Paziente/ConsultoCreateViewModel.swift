import Foundation
import Observation
import os

@MainActor
@Observable
final class ConsultoCreateViewModel {
    private let service: PazienteService
    private let patientID: Int

    var data: Date
    var problemaIniziale = ""
    var requiredFields = RequiredFieldsConfiguration()
    private(set) var isSaving = false
    var errorMessage: String?

    var canSave: Bool {
        (!requiredFields.isRequired(
            entity: "consulto",
            field: "data",
            apiRequired: true,
            dateField: true
        ) || PatientDate.parse(ISO8601DateFormatter().string(from: data)) != nil)
            && (!requiredFields.isRequired(entity: "consulto", field: "problema_iniziale")
                || !problemaIniziale.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
    }

    init(service: PazienteService, patientID: Int, data: Date = Date()) {
        self.service = service
        self.patientID = patientID
        self.data = data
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
        isSaving = true
        defer { isSaving = false }

        AppLogger.patients.info("Creating consultation")
        do {
            let saved = try await service.createConsulto(
                patientId: patientID,
                data: ISO8601DateFormatter().string(from: data),
                problemaIniziale: problemaIniziale.isEmpty ? nil : problemaIniziale
            )
            AppLogger.patients.info("Consultation created")
            return saved
        } catch {
            AppLogger.patients.error("Consultation creation failed")
            errorMessage = String(localized: "consulto.form.saveError")
            return nil
        }
    }
}
