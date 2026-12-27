import SwiftUI
import os

struct TrattamentoFormView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var data: String?
    @State private var descrizione: String
    @State private var errorMessage: String?
    @Binding private var graph: ConsultoGraph
    private let service: PazienteService
    private let trattamento: Trattamento?

    init(service: PazienteService, graph: Binding<ConsultoGraph>, trattamento: Trattamento?) {
        self.service = service
        _graph = graph
        self.trattamento = trattamento
        _data = State(initialValue: trattamento?.data)
        _descrizione = State(initialValue: trattamento?.descrizione ?? "")
    }

    var body: some View {
        Form {
            PatientDateField("consulto.trattamento.data", value: $data)
            TextField("consulto.trattamento.descrizione", text: $descrizione)
        }
        .navigationTitle(trattamento == nil ? "consulto.trattamento.addTitle" : "consulto.trattamento.editTitle")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("common.save") { Task { await save() } }
                    .disabled(data != nil && data.flatMap { PatientDate.parse($0) } == nil)
            }
        }
        .alert("common.error", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
            Button("common.ok", role: .cancel) {}
        } message: { if let errorMessage { Text(errorMessage) } }
    }

    private func save() async {
        guard data == nil || data.flatMap({ PatientDate.parse($0) }) != nil else {
            AppLogger.patients.error("Cannot save treatment with an invalid date")
            return
        }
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
                graph.trattamenti = graph.trattamenti.map { $0.id == saved.id ? saved : $0 }
            } else {
                saved = try await service.createTrattamento(
                    patientId: graph.consulto.patientId,
                    consultoId: graph.consulto.id,
                    data: data,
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
