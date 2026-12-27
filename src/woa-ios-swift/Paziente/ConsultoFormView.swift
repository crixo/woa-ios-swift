import SwiftUI
import os

struct ConsultoFormView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var data: String?
    @State private var problemaIniziale: String
    @State private var errorMessage: String?
    @Binding private var graph: ConsultoGraph
    private let service: PazienteService
    private let consulto: Consulto

    init(service: PazienteService, graph: Binding<ConsultoGraph>, consulto: Consulto) {
        self.service = service
        _graph = graph
        self.consulto = consulto
        _data = State(initialValue: consulto.data)
        _problemaIniziale = State(initialValue: consulto.problemaIniziale ?? "")
    }

    var body: some View {
        Form {
            PatientDateField("consulto.form.data", value: $data, required: true)
            TextField("consulto.form.problemaIniziale", text: $problemaIniziale)
        }
        .navigationTitle("consulto.form.editTitle")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("common.save") { Task { await save() } }
                    .disabled(data.flatMap { PatientDate.parse($0) } == nil)
            }
        }
        .alert("common.error", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
            Button("common.ok", role: .cancel) {}
        } message: {
            if let errorMessage { Text(errorMessage) }
        }
    }

    private func save() async {
        guard let data, PatientDate.parse(data) != nil else {
            AppLogger.patients.error("Cannot save consultation with an invalid date")
            return
        }
        do {
            let updated = try await service.updateConsulto(
                patientId: consulto.patientId,
                consultoId: consulto.id,
                data: data,
                problemaIniziale: problemaIniziale.isEmpty ? nil : problemaIniziale
            )
            graph.consulto = updated
            AppLogger.patients.info("Consultation updated")
            dismiss()
        } catch {
            AppLogger.patients.error("Consultation update failed")
            errorMessage = String(localized: "consulto.form.saveError")
        }
    }
}
