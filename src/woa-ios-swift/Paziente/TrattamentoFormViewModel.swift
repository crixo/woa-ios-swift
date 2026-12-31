import Foundation
import Observation
import os

@MainActor
@Observable
final class TrattamentoFormViewModel {
    private let service: PazienteService
    private let graph: ConsultoGraph
    private let trattamento: Trattamento?

    var data: String?
    var descrizione: String
    var requiredFields = RequiredFieldsConfiguration()
    private(set) var isSaving = false
    var errorMessage: String?

    var isEditing: Bool { trattamento != nil }

    var canSave: Bool {
        (!requiredFields.isRequired(entity: "trattamento", field: "descrizione")
            || !descrizione.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && (!requiredFields.isRequired(entity: "trattamento", field: "data", dateField: true)
                || data.flatMap { PatientDate.parse($0) } != nil)
            && (data == nil || data.flatMap { PatientDate.parse($0) } != nil)
    }

    init(service: PazienteService, graph: ConsultoGraph, trattamento: Trattamento?) {
        self.service = service
        self.graph = graph
        self.trattamento = trattamento
        data = trattamento?.data
        descrizione = trattamento?.descrizione ?? ""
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

    func save() async -> Trattamento? {
        guard canSave, !isSaving else { return nil }
        guard data == nil || data.flatMap({ PatientDate.parse($0) }) != nil else {
            AppLogger.patients.error("Cannot save treatment with an invalid date")
            return nil
        }

        isSaving = true
        defer { isSaving = false }
        do {
            let saved: Trattamento
            if let trattamento {
                saved = try await service.updateTrattamento(
                    patientId: graph.consulto.patientId,
                    consultoId: graph.consulto.id,
                    trattamentoId: trattamento.id,
                    data: data,
                    descrizione: descrizione.isEmpty ? nil : descrizione
                )
            } else {
                saved = try await service.createTrattamento(
                    patientId: graph.consulto.patientId,
                    consultoId: graph.consulto.id,
                    data: data,
                    descrizione: descrizione.isEmpty ? nil : descrizione
                )
            }
            AppLogger.patients.info("Treatment saved")
            return saved
        } catch {
            AppLogger.patients.error("Treatment save failed")
            errorMessage = String(localized: "consulto.form.saveError")
            return nil
        }
    }
}
