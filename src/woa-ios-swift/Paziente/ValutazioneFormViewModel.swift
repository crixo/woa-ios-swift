import Foundation
import Observation
import os

@MainActor
@Observable
final class ValutazioneFormViewModel {
    private let service: PazienteService
    private let graph: ConsultoGraph
    private let valutazione: Valutazione?

    var strutturale: String
    var cranioSacrale: String
    var akOrtodontica: String
    var requiredFields = RequiredFieldsConfiguration()
    private(set) var isSaving = false
    var errorMessage: String?

    var isEditing: Bool { valutazione != nil }

    var canSave: Bool {
        (!requiredFields.isRequired(entity: "valutazione", field: "strutturale")
            || !strutturale.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && (!requiredFields.isRequired(entity: "valutazione", field: "cranio_sacrale")
                || !cranioSacrale.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && (!requiredFields.isRequired(entity: "valutazione", field: "ak_ortodontica")
                || !akOrtodontica.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
    }

    init(service: PazienteService, graph: ConsultoGraph, valutazione: Valutazione?) {
        self.service = service
        self.graph = graph
        self.valutazione = valutazione
        strutturale = valutazione?.strutturale ?? ""
        cranioSacrale = valutazione?.cranioSacrale ?? ""
        akOrtodontica = valutazione?.akOrtodontica ?? ""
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

    func save() async -> Valutazione? {
        guard canSave, !isSaving else { return nil }
        isSaving = true
        defer { isSaving = false }
        do {
            let saved: Valutazione
            if let valutazione {
                saved = try await service.updateValutazione(
                    patientId: graph.consulto.patientId,
                    consultoId: graph.consulto.id,
                    valutazioneId: valutazione.id,
                    strutturale: strutturale.isEmpty ? nil : strutturale,
                    cranioSacrale: cranioSacrale.isEmpty ? nil : cranioSacrale,
                    akOrtodontica: akOrtodontica.isEmpty ? nil : akOrtodontica
                )
            } else {
                saved = try await service.createValutazione(
                    patientId: graph.consulto.patientId,
                    consultoId: graph.consulto.id,
                    strutturale: strutturale.isEmpty ? nil : strutturale,
                    cranioSacrale: cranioSacrale.isEmpty ? nil : cranioSacrale,
                    akOrtodontica: akOrtodontica.isEmpty ? nil : akOrtodontica
                )
            }
            AppLogger.patients.info("Evaluation saved")
            return saved
        } catch {
            AppLogger.patients.error("Evaluation save failed")
            errorMessage = String(localized: "consulto.form.saveError")
            return nil
        }
    }
}
