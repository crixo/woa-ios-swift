import SwiftUI
import os

struct ValutazioneFormView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var strutturale: String
    @State private var cranioSacrale: String
    @State private var akOrtodontica: String
    @State private var errorMessage: String?
    @State private var requiredFields = RequiredFieldsConfiguration()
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
            requiredTextField("consulto.valutazione.strutturale", field: "strutturale", value: $strutturale)
            requiredTextField("consulto.valutazione.cranioSacrale", field: "cranio_sacrale", value: $cranioSacrale)
            requiredTextField("consulto.valutazione.akOrtodontica", field: "ak_ortodontica", value: $akOrtodontica)
        }
        .navigationTitle(valutazione == nil ? "consulto.valutazione.addTitle" : "consulto.valutazione.editTitle")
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
            if requiredFields.isRequired(entity: "valutazione", field: field) {
                Text("*")
            }
        }
    }

    private var canSave: Bool {
        (!requiredFields.isRequired(entity: "valutazione", field: "strutturale")
            || !strutturale.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && (!requiredFields.isRequired(entity: "valutazione", field: "cranio_sacrale")
                || !cranioSacrale.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && (!requiredFields.isRequired(entity: "valutazione", field: "ak_ortodontica")
                || !akOrtodontica.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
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
