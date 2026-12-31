import Foundation
import Observation
import os

@MainActor
@Observable
final class AnamnesiProssimaFormViewModel {
    private let service: PazienteService
    private let graph: ConsultoGraph
    private let anamnesi: AnamnesiProssima?

    var primaVolta: String
    var tipologia: String
    var localizzazione: String
    var irradiazione: String
    var periodoInsorgenza: String
    var durata: String
    var familiarita: String
    var altreTerapie: String
    var varie: String
    var requiredFields = RequiredFieldsConfiguration()
    private(set) var isSaving = false
    var errorMessage: String?

    var isEditing: Bool { anamnesi != nil }

    var canSave: Bool {
        (!requiredFields.isRequired(entity: "anamnesi_prossima", field: "prima_volta")
            || !primaVolta.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && (!requiredFields.isRequired(entity: "anamnesi_prossima", field: "tipologia")
                || !tipologia.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && (!requiredFields.isRequired(entity: "anamnesi_prossima", field: "localizzazione")
                || !localizzazione.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && (!requiredFields.isRequired(entity: "anamnesi_prossima", field: "irradiazione")
                || !irradiazione.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && (!requiredFields.isRequired(entity: "anamnesi_prossima", field: "periodo_insorgenza")
                || !periodoInsorgenza.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && (!requiredFields.isRequired(entity: "anamnesi_prossima", field: "durata")
                || !durata.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && (!requiredFields.isRequired(entity: "anamnesi_prossima", field: "familiarita")
                || !familiarita.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && (!requiredFields.isRequired(entity: "anamnesi_prossima", field: "altre_terapie")
                || !altreTerapie.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && (!requiredFields.isRequired(entity: "anamnesi_prossima", field: "varie")
                || !varie.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
    }

    init(
        service: PazienteService,
        graph: ConsultoGraph,
        anamnesi: AnamnesiProssima?
    ) {
        self.service = service
        self.graph = graph
        self.anamnesi = anamnesi
        primaVolta = anamnesi?.primaVolta ?? ""
        tipologia = anamnesi?.tipologia ?? ""
        localizzazione = anamnesi?.localizzazione ?? ""
        irradiazione = anamnesi?.irradiazione ?? ""
        periodoInsorgenza = anamnesi?.periodoInsorgenza ?? ""
        durata = anamnesi?.durata ?? ""
        familiarita = anamnesi?.familiarita ?? ""
        altreTerapie = anamnesi?.altreTerapie ?? ""
        varie = anamnesi?.varie ?? ""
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

    func save() async -> AnamnesiProssima? {
        guard canSave, !isSaving else { return nil }
        isSaving = true
        defer { isSaving = false }
        let request = AnamnesiProssima.AnamnesiProssimaRequest(
            primaVolta: primaVolta.isEmpty ? nil : primaVolta,
            tipologia: tipologia.isEmpty ? nil : tipologia,
            localizzazione: localizzazione.isEmpty ? nil : localizzazione,
            irradiazione: irradiazione.isEmpty ? nil : irradiazione,
            periodoInsorgenza: periodoInsorgenza.isEmpty ? nil : periodoInsorgenza,
            durata: durata.isEmpty ? nil : durata,
            familiarita: familiarita.isEmpty ? nil : familiarita,
            altreTerapie: altreTerapie.isEmpty ? nil : altreTerapie,
            varie: varie.isEmpty ? nil : varie
        )
        do {
            let saved = try await service.saveAnamnesiProssima(
                patientId: graph.consulto.patientId,
                consultoId: graph.consulto.id,
                exists: anamnesi != nil,
                anamnesi: request
            )
            AppLogger.patients.info("Next anamnesis saved")
            return saved
        } catch {
            AppLogger.patients.error("Next anamnesis save failed")
            errorMessage = String(localized: "consulto.form.saveError")
            return nil
        }
    }
}
