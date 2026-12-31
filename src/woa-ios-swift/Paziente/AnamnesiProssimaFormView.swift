import SwiftUI
import os

struct AnamnesiProssimaFormView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var primaVolta: String
    @State private var tipologia: String
    @State private var localizzazione: String
    @State private var irradiazione: String
    @State private var periodoInsorgenza: String
    @State private var durata: String
    @State private var familiarita: String
    @State private var altreTerapie: String
    @State private var varie: String
    @State private var errorMessage: String?
    @State private var requiredFields = RequiredFieldsConfiguration()
    @Binding private var graph: ConsultoGraph
    private let service: PazienteService
    private let anamnesi: AnamnesiProssima?

    init(service: PazienteService, graph: Binding<ConsultoGraph>, anamnesi: AnamnesiProssima?) {
        self.service = service
        _graph = graph
        self.anamnesi = anamnesi
        _primaVolta = State(initialValue: anamnesi?.primaVolta ?? "")
        _tipologia = State(initialValue: anamnesi?.tipologia ?? "")
        _localizzazione = State(initialValue: anamnesi?.localizzazione ?? "")
        _irradiazione = State(initialValue: anamnesi?.irradiazione ?? "")
        _periodoInsorgenza = State(initialValue: anamnesi?.periodoInsorgenza ?? "")
        _durata = State(initialValue: anamnesi?.durata ?? "")
        _familiarita = State(initialValue: anamnesi?.familiarita ?? "")
        _altreTerapie = State(initialValue: anamnesi?.altreTerapie ?? "")
        _varie = State(initialValue: anamnesi?.varie ?? "")
    }

    var body: some View {
        Form {
            requiredTextField("consulto.anamnesiProssima.primaVolta", field: "prima_volta", value: $primaVolta)
            requiredTextField("consulto.anamnesiProssima.tipologia", field: "tipologia", value: $tipologia)
            requiredTextField("consulto.anamnesiProssima.localizzazione", field: "localizzazione", value: $localizzazione)
            requiredTextField("consulto.anamnesiProssima.irradiazione", field: "irradiazione", value: $irradiazione)
            requiredTextField("consulto.anamnesiProssima.periodoInsorgenza", field: "periodo_insorgenza", value: $periodoInsorgenza)
            requiredTextField("consulto.anamnesiProssima.durata", field: "durata", value: $durata)
            requiredTextField("consulto.anamnesiProssima.familiarita", field: "familiarita", value: $familiarita)
            requiredTextField("consulto.anamnesiProssima.altreTerapie", field: "altre_terapie", value: $altreTerapie)
            requiredTextField("consulto.anamnesiProssima.varie", field: "varie", value: $varie)
        }
        .navigationTitle(anamnesi == nil ? "consulto.anamnesiProssima.addTitle" : "consulto.anamnesiProssima.editTitle")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("common.save") { Task { await save() } }
                    .disabled(!canSave)
            }
        }
        .alert("common.error", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
            Button("common.ok", role: .cancel) {}
        } message: { if let errorMessage { Text(errorMessage) } }
        .task {
            await loadRequiredFields()
        }
    }

    @ViewBuilder
    private func requiredTextField(
        _ label: LocalizedStringKey,
        field: String,
        value: Binding<String>
    ) -> some View {
        HStack {
            TextField(label, text: value)
            if requiredFields.isRequired(entity: "anamnesi_prossima", field: field) {
                Text("*")
            }
        }
    }

    private var canSave: Bool {
        (!requiredFields.isRequired(entity: "anamnesi_prossima", field: "prima_volta")
            || !primaVolta.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && (!requiredFields.isRequired(entity: "anamnesi_prossima", field: "tipologia") || !tipologia.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && (!requiredFields.isRequired(entity: "anamnesi_prossima", field: "localizzazione") || !localizzazione.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && (!requiredFields.isRequired(entity: "anamnesi_prossima", field: "irradiazione") || !irradiazione.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && (!requiredFields.isRequired(entity: "anamnesi_prossima", field: "periodo_insorgenza") || !periodoInsorgenza.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && (!requiredFields.isRequired(entity: "anamnesi_prossima", field: "durata") || !durata.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && (!requiredFields.isRequired(entity: "anamnesi_prossima", field: "familiarita") || !familiarita.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && (!requiredFields.isRequired(entity: "anamnesi_prossima", field: "altre_terapie") || !altreTerapie.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && (!requiredFields.isRequired(entity: "anamnesi_prossima", field: "varie") || !varie.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
    }

    private func loadRequiredFields() async {
        do {
            requiredFields = try await service.requiredFields()
        } catch {
            AppLogger.patients.error("Required field configuration loading failed")
            errorMessage = String(localized: "consulto.form.requiredFieldsLoadError")
        }
    }

    private func save() async {
        guard canSave else { return }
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
            graph.anamnesiProssima = saved
            AppLogger.patients.info("Next anamnesis saved")
            dismiss()
        } catch {
            AppLogger.patients.error("Next anamnesis save failed")
            errorMessage = String(localized: "consulto.form.saveError")
        }
    }
}
