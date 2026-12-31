import Foundation
import Observation
import os

@MainActor
@Observable
final class PazienteFormViewModel {
    private let service: PazienteService
    private let patient: Paziente?

    var nome: String
    var cognome: String
    var professione: String
    var indirizzo: String
    var citta: String
    var telefono: String
    var cellulare: String
    var prov: String
    var cap: String
    var email: String
    var dataNascita: String?
    var requiredFields = RequiredFieldsConfiguration()
    var provinces: [LookupProvince] = []
    private(set) var isSaving = false
    private(set) var createdPatient: Paziente?
    var errorMessage: String?
    var lookupErrorMessage: String?

    var isEditing: Bool { patient != nil }

    var clearsUnsupportedField: Bool {
        (patient?.prov?.isEmpty == false && prov.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            || (patient?.email?.isEmpty == false && email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            || (patient?.dataNascita != nil && dataNascita == nil)
    }

    var canSave: Bool {
        (!requiredFields.isRequired(entity: "paziente", field: "nome", apiRequired: true)
            || !nome.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && (!requiredFields.isRequired(entity: "paziente", field: "cognome", apiRequired: true)
                || !cognome.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && (!requiredFields.isRequired(entity: "paziente", field: "data_nascita", dateField: true)
                || (dataNascita != nil && dataNascita.flatMap { PatientDate.parse($0) } != nil))
            && (!requiredFields.isRequired(entity: "paziente", field: "professione")
                || !professione.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && (!requiredFields.isRequired(entity: "paziente", field: "indirizzo")
                || !indirizzo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && (!requiredFields.isRequired(entity: "paziente", field: "citta")
                || !citta.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && (!requiredFields.isRequired(entity: "paziente", field: "prov")
                || !prov.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && (!requiredFields.isRequired(entity: "paziente", field: "cap")
                || !cap.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && (!requiredFields.isRequired(entity: "paziente", field: "telefono")
                || !telefono.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && (!requiredFields.isRequired(entity: "paziente", field: "cellulare")
                || !cellulare.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && (!requiredFields.isRequired(entity: "paziente", field: "email")
                || !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && !clearsUnsupportedField
            && (dataNascita == nil || dataNascita.flatMap { PatientDate.parse($0) } != nil)
    }

    init(service: PazienteService, patient: Paziente?) {
        self.service = service
        self.patient = patient
        nome = patient?.nome ?? ""
        cognome = patient?.cognome ?? ""
        professione = patient?.professione ?? ""
        indirizzo = patient?.indirizzo ?? ""
        citta = patient?.citta ?? ""
        telefono = patient?.telefono ?? ""
        cellulare = patient?.cellulare ?? ""
        prov = patient?.prov ?? ""
        cap = patient?.cap ?? ""
        email = patient?.email ?? ""
        dataNascita = patient?.dataNascita
    }

    func loadRequiredFields() async {
        do {
            requiredFields = try await service.requiredFields()
            AppLogger.patients.info("Required field configuration loaded")
        } catch {
            AppLogger.patients.error("Required field configuration loading failed")
            errorMessage = String(localized: "paziente.form.requiredFieldsLoadError")
        }
    }

    func loadProvinces() async {
        do {
            provinces = try await service.lookupProvinces()
        } catch {
            AppLogger.patients.error("Province lookup loading failed")
            lookupErrorMessage = String(localized: "paziente.lookup.loadError")
        }
    }

    func load() async {
        await loadRequiredFields()
        await loadProvinces()
    }

    func save() async -> Paziente? {
        guard canSave, !isSaving, createdPatient == nil else { return nil }

        isSaving = true
        errorMessage = nil
        defer { isSaving = false }

        let request = PazienteRequest(
            cognome: cognome.trimmingCharacters(in: .whitespacesAndNewlines),
            nome: nome.trimmingCharacters(in: .whitespacesAndNewlines),
            professione: optionalValue(professione, previous: patient?.professione),
            indirizzo: optionalValue(indirizzo, previous: patient?.indirizzo),
            citta: optionalValue(citta, previous: patient?.citta),
            telefono: optionalValue(telefono, previous: patient?.telefono),
            cellulare: optionalValue(cellulare, previous: patient?.cellulare),
            prov: optionalValue(prov, previous: patient?.prov),
            cap: optionalValue(cap, previous: patient?.cap),
            email: optionalValue(email, previous: patient?.email),
            dataNascita: isEditing && dataNascita == patient?.dataNascita ? nil : dataNascita
        )
        AppLogger.patients.info("Saving patient")
        do {
            let saved: Paziente
            if let patient {
                saved = try await service.update(id: patient.id, patient: request)
            } else {
                saved = try await service.create(request)
                createdPatient = saved
            }
            AppLogger.patients.info("Patient saved")
            return saved
        } catch {
            AppLogger.patients.error("Patient save failed")
            errorMessage = String(localized: "paziente.form.saveError")
            return nil
        }
    }

    private func optionalValue(_ value: String, previous: String?) -> String? {
        if isEditing && value == (previous ?? "") {
            return nil
        }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return previous?.isEmpty == false ? "" : nil
        }
        return trimmed
    }
}
