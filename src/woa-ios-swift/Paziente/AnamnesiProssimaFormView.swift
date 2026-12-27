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
            TextField("consulto.anamnesiProssima.primaVolta", text: $primaVolta)
            TextField("consulto.anamnesiProssima.tipologia", text: $tipologia)
            TextField("consulto.anamnesiProssima.localizzazione", text: $localizzazione)
            TextField("consulto.anamnesiProssima.irradiazione", text: $irradiazione)
            TextField("consulto.anamnesiProssima.periodoInsorgenza", text: $periodoInsorgenza)
            TextField("consulto.anamnesiProssima.durata", text: $durata)
            TextField("consulto.anamnesiProssima.familiarita", text: $familiarita)
            TextField("consulto.anamnesiProssima.altreTerapie", text: $altreTerapie)
            TextField("consulto.anamnesiProssima.varie", text: $varie)
        }
        .navigationTitle(anamnesi == nil ? "consulto.anamnesiProssima.addTitle" : "consulto.anamnesiProssima.editTitle")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) { Button("common.cancel") { dismiss() } }
            ToolbarItem(placement: .primaryAction) { Button("common.save") { Task { await save() } } }
        }
        .alert("common.error", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
            Button("common.ok", role: .cancel) {}
        } message: { if let errorMessage { Text(errorMessage) } }
    }

    private func save() async {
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
