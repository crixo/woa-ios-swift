import SwiftUI
import os

struct TrattamentoFormView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var data: String?
    @State private var descrizione: String
    @State private var errorMessage: String?
    @State private var requiredFields = RequiredFieldsConfiguration()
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
            PatientDateField(
                "consulto.trattamento.data",
                value: $data,
                required: requiredFields.isRequired(entity: "trattamento", field: "data", dateField: true)
            )
            HStack {
                TextField("consulto.trattamento.descrizione", text: $descrizione)
                if requiredFields.isRequired(entity: "trattamento", field: "descrizione") {
                    Text("*")
                }
            }
        }
        .navigationTitle(trattamento == nil ? "consulto.trattamento.addTitle" : "consulto.trattamento.editTitle")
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

    private var canSave: Bool {
        (!requiredFields.isRequired(entity: "trattamento", field: "descrizione")
            || !descrizione.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && (!requiredFields.isRequired(entity: "trattamento", field: "data", dateField: true)
                || data.flatMap { PatientDate.parse($0) } != nil)
            && (data == nil || data.flatMap { PatientDate.parse($0) } != nil)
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
