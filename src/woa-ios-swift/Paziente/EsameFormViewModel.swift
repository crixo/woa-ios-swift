import Foundation
import Observation
import os

@MainActor
@Observable
final class EsameFormViewModel {
    private let service: PazienteService
    private let graph: ConsultoGraph
    private let esame: Esame?

    var data: String?
    var descrizione: String
    var tipo: String
    var lookupOptions: [LookupWithId] = []
    var requiredFields = RequiredFieldsConfiguration()
    private(set) var isSaving = false
    var errorMessage: String?

    var isEditing: Bool { esame != nil }

    var canSave: Bool {
        (!requiredFields.isRequired(entity: "esame", field: "tipo", apiRequired: true)
            || Int(tipo).map { $0 > 0 } == true)
            && (!requiredFields.isRequired(entity: "esame", field: "descrizione")
                || !descrizione.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && (!requiredFields.isRequired(entity: "esame", field: "data", dateField: true)
                || data.flatMap { PatientDate.parse($0) } != nil)
            && (data == nil || data.flatMap { PatientDate.parse($0) } != nil)
    }

    init(service: PazienteService, graph: ConsultoGraph, esame: Esame?) {
        self.service = service
        self.graph = graph
        self.esame = esame
        data = esame?.data
        descrizione = esame?.descrizione ?? ""
        tipo = esame.map { String($0.tipo) } ?? ""
    }

    func load() async {
        do {
            lookupOptions = try await service.lookupEsami()
        } catch {
            AppLogger.patients.error("Exam lookup loading failed")
            errorMessage = String(localized: "paziente.lookup.loadError")
        }
        do {
            requiredFields = try await service.requiredFields()
            AppLogger.patients.info("Required field configuration loaded")
        } catch {
            AppLogger.patients.error("Required field configuration loading failed")
            errorMessage = String(localized: "consulto.form.requiredFieldsLoadError")
        }
    }

    func save() async -> Esame? {
        guard canSave, !isSaving, let tipoValue = Int(tipo), tipoValue > 0 else { return nil }
        guard data == nil || data.flatMap({ PatientDate.parse($0) }) != nil else {
            AppLogger.patients.error("Cannot save exam with an invalid date")
            return nil
        }

        isSaving = true
        defer { isSaving = false }
        do {
            let saved: Esame
            if let esame {
                saved = try await service.updateEsame(
                    patientId: graph.consulto.patientId,
                    consultoId: graph.consulto.id,
                    esameId: esame.id,
                    data: data,
                    descrizione: descrizione.isEmpty ? nil : descrizione,
                    tipo: tipoValue
                )
            } else {
                saved = try await service.createEsame(
                    patientId: graph.consulto.patientId,
                    consultoId: graph.consulto.id,
                    data: data,
                    descrizione: descrizione.isEmpty ? nil : descrizione,
                    tipo: tipoValue
                )
            }
            AppLogger.patients.info("Exam saved")
            return saved
        } catch {
            AppLogger.patients.error("Exam save failed")
            errorMessage = String(localized: "consulto.form.saveError")
            return nil
        }
    }
}
