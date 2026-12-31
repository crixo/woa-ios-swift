import SwiftUI
import os

struct ConsultoFormView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var data: String?
    @State private var problemaIniziale: String
    @State private var errorMessage: String?
    @State private var requiredFields = RequiredFieldsConfiguration()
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
            PatientDateField(
                "consulto.form.data",
                value: $data,
                required: requiredFields.isRequired(
                    entity: "consulto",
                    field: "data",
                    apiRequired: true,
                    dateField: true
                )
            )
            HStack {
                TextField("consulto.form.problemaIniziale", text: $problemaIniziale)
                if requiredFields.isRequired(entity: "consulto", field: "problema_iniziale") {
                    Text("*")
                }
            }
        }
        .navigationTitle("consulto.form.editTitle")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("common.save") { Task { await save() } }
                    .disabled(!canSave)
            }
        }
        .alert("common.error", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
            Button("common.ok", role: .cancel) {}
        } message: {
            if let errorMessage { Text(errorMessage) }
        }
        .task {
            await loadRequiredFields()
        }
    }

    private var canSave: Bool {
        (!requiredFields.isRequired(entity: "consulto", field: "data", apiRequired: true, dateField: true)
            || data.flatMap { PatientDate.parse($0) } != nil)
            && (!requiredFields.isRequired(entity: "consulto", field: "problema_iniziale")
                || !problemaIniziale.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
    }

    private func loadRequiredFields() async {
        do {
            requiredFields = try await service.requiredFields()
            AppLogger.patients.info("Required field configuration loaded")
        } catch {
            AppLogger.patients.error("Required field configuration loading failed")
            errorMessage = String(localized: "consulto.form.requiredFieldsLoadError")
        }
    }

    private func save() async {
        guard canSave else { return }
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
