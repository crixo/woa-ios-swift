import SwiftUI
import os

struct EsameFormView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var data: String
    @State private var descrizione: String
    @State private var tipo: String
    @State private var errorMessage: String?
    @Binding private var graph: ConsultoGraph
    private let service: PazienteService
    private let esame: Esame?

    init(service: PazienteService, graph: Binding<ConsultoGraph>, esame: Esame?) {
        self.service = service
        _graph = graph
        self.esame = esame
        _data = State(initialValue: esame?.data ?? "")
        _descrizione = State(initialValue: esame?.descrizione ?? "")
        _tipo = State(initialValue: esame.map { String($0.tipo) } ?? "")
    }

    var body: some View {
        Form {
            TextField("consulto.esame.data", text: $data)
            TextField("consulto.esame.descrizione", text: $descrizione)
            TextField("consulto.esame.tipo", text: $tipo)
                .keyboardType(.numberPad)
        }
        .navigationTitle(esame == nil ? "consulto.esame.addTitle" : "consulto.esame.editTitle")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) { Button("common.cancel") { dismiss() } }
            ToolbarItem(placement: .primaryAction) {
                Button("common.save") { Task { await save() } }
                    .disabled(Int(tipo) == nil)
            }
        }
        .alert("common.error", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
            Button("common.ok", role: .cancel) {}
        } message: { if let errorMessage { Text(errorMessage) } }
    }

    private func save() async {
        guard let tipoValue = Int(tipo) else { return }
        do {
            let saved: Esame
            if let esame {
                saved = try await service.updateEsame(
                    patientId: graph.consulto.patientId,
                    consultoId: graph.consulto.id,
                    esameId: esame.id,
                    data: data.isEmpty ? nil : data,
                    descrizione: descrizione.isEmpty ? nil : descrizione,
                    tipo: tipoValue
                )
                graph.esami = graph.esami.map { $0.id == saved.id ? saved : $0 }
            } else {
                saved = try await service.createEsame(
                    patientId: graph.consulto.patientId,
                    consultoId: graph.consulto.id,
                    data: data.isEmpty ? nil : data,
                    descrizione: descrizione.isEmpty ? nil : descrizione,
                    tipo: tipoValue
                )
                graph.esami.append(saved)
            }
            AppLogger.patients.info("Exam saved")
            dismiss()
        } catch {
            AppLogger.patients.error("Exam save failed")
            errorMessage = String(localized: "consulto.form.saveError")
        }
    }
}
