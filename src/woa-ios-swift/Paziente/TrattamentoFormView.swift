import SwiftUI
import os

struct TrattamentoFormView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var data: String
    @State private var descrizione: String
    @State private var errorMessage: String?
    @Binding private var graph: ConsultoGraph
    private let service: PazienteService
    private let trattamento: Trattamento?

    init(service: PazienteService, graph: Binding<ConsultoGraph>, trattamento: Trattamento?) {
        self.service = service
        _graph = graph
        self.trattamento = trattamento
        _data = State(initialValue: trattamento?.data ?? "")
        _descrizione = State(initialValue: trattamento?.descrizione ?? "")
    }

    var body: some View {
        Form {
            TextField("consulto.trattamento.data", text: $data)
            TextField("consulto.trattamento.descrizione", text: $descrizione)
        }
        .navigationTitle(trattamento == nil ? "consulto.trattamento.addTitle" : "consulto.trattamento.editTitle")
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
            let saved: Trattamento
            if let trattamento {
                saved = try await service.updateTrattamento(
                    patientId: graph.consulto.patientId,
                    consultoId: graph.consulto.id,
                    trattamentoId: trattamento.id,
                    data: data.isEmpty ? nil : data,
                    descrizione: descrizione.isEmpty ? nil : descrizione
                )
                graph.trattamenti = graph.trattamenti.map { $0.id == saved.id ? saved : $0 }
            } else {
                saved = try await service.createTrattamento(
                    patientId: graph.consulto.patientId,
                    consultoId: graph.consulto.id,
                    data: data.isEmpty ? nil : data,
                    descrizione: descrizione.isEmpty ? nil : descrizione
                )
                graph.trattamenti.append(saved)
            }
            AppLogger.patients.info("Treatment saved")
            dismiss()
        } catch {
            AppLogger.patients.error("Treatment save failed")
            errorMessage = String(localized: "consulto.form.saveError")
        }
    }
}
