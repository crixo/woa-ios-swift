import SwiftUI
import os

struct ValutazioneFormView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var strutturale: String
    @State private var cranioSacrale: String
    @State private var akOrtodontica: String
    @State private var errorMessage: String?
    @Binding private var graph: ConsultoGraph
    private let service: PazienteService
    private let valutazione: Valutazione?

    init(service: PazienteService, graph: Binding<ConsultoGraph>, valutazione: Valutazione?) {
        self.service = service
        _graph = graph
        self.valutazione = valutazione
        _strutturale = State(initialValue: valutazione?.strutturale ?? "")
        _cranioSacrale = State(initialValue: valutazione?.cranioSacrale ?? "")
        _akOrtodontica = State(initialValue: valutazione?.akOrtodontica ?? "")
    }

    var body: some View {
        Form {
            TextField("consulto.valutazione.strutturale", text: $strutturale)
            TextField("consulto.valutazione.cranioSacrale", text: $cranioSacrale)
            TextField("consulto.valutazione.akOrtodontica", text: $akOrtodontica)
        }
        .navigationTitle(valutazione == nil ? "consulto.valutazione.addTitle" : "consulto.valutazione.editTitle")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) { Button("common.cancel") { dismiss() } }
            ToolbarItem(placement: .primaryAction) { Button("common.save") { Task { await save() } } }
        }
        .alert("common.error", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
            Button("common.ok", role: .cancel) {}
        } message: { if let errorMessage { Text(errorMessage) } }
    }

    private func save() async {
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
                graph.valutazioni = graph.valutazioni.map { $0.id == saved.id ? saved : $0 }
            } else {
                saved = try await service.createValutazione(
                    patientId: graph.consulto.patientId,
                    consultoId: graph.consulto.id,
                    strutturale: strutturale.isEmpty ? nil : strutturale,
                    cranioSacrale: cranioSacrale.isEmpty ? nil : cranioSacrale,
                    akOrtodontica: akOrtodontica.isEmpty ? nil : akOrtodontica
                )
                graph.valutazioni.append(saved)
            }
            AppLogger.patients.info("Evaluation saved")
            dismiss()
        } catch {
            AppLogger.patients.error("Evaluation save failed")
            errorMessage = String(localized: "consulto.form.saveError")
        }
    }
}
