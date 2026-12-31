import SwiftUI
import os

struct EsameFormView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var data: String?
    @State private var descrizione: String
    @State private var tipo: String
    @State private var lookupOptions: [LookupWithId] = []
    @State private var errorMessage: String?
    @State private var requiredFields = RequiredFieldsConfiguration()
    @Binding private var graph: ConsultoGraph
    private let service: PazienteService
    private let esame: Esame?

    init(service: PazienteService, graph: Binding<ConsultoGraph>, esame: Esame?) {
        self.service = service
        _graph = graph
        self.esame = esame
        _data = State(initialValue: esame?.data)
        _descrizione = State(initialValue: esame?.descrizione ?? "")
        _tipo = State(initialValue: esame.map { String($0.tipo) } ?? "")
    }

    var body: some View {
        Form {
            PatientDateField(
                "consulto.esame.data",
                value: $data,
                required: requiredFields.isRequired(entity: "esame", field: "data", dateField: true)
            )
            HStack {
                TextField("consulto.esame.descrizione", text: $descrizione)
                if requiredFields.isRequired(entity: "esame", field: "descrizione") {
                    Text("*")
                }
            }
            LookupPicker(
                title: "consulto.esame.tipo",
                selection: $tipo,
                options: lookupOptions,
                optionValue: { String($0.id) },
                optionLabel: { $0.descrizione },
                required: requiredFields.isRequired(entity: "esame", field: "tipo", apiRequired: true)
            )
        }
        .navigationTitle(esame == nil ? "consulto.esame.addTitle" : "consulto.esame.editTitle")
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
            do {
                lookupOptions = try await service.lookupEsami()
            } catch {
                AppLogger.patients.error("Exam lookup loading failed")
                errorMessage = String(localized: "paziente.lookup.loadError")
            }
            await loadRequiredFields()
        }
    }

    private var canSave: Bool {
        (!requiredFields.isRequired(entity: "esame", field: "tipo", apiRequired: true)
            || Int(tipo).map { $0 > 0 } == true)
            && (!requiredFields.isRequired(entity: "esame", field: "descrizione")
                || !descrizione.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            && (!requiredFields.isRequired(entity: "esame", field: "data", dateField: true)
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
        guard canSave, let tipoValue = Int(tipo), tipoValue > 0 else { return }
        guard data == nil || data.flatMap({ PatientDate.parse($0) }) != nil else {
            AppLogger.patients.error("Cannot save exam with an invalid date")
            return
        }
        do {
            let saved: Esame
            if let esame {
                saved = try await service.updateEsame(
                    patientId: graph.consulto.patientId,
                    consultoId: graph.consulto.id,
                    esameId: esame.id,
                    data: data,
                    descrizione: descrizione.isEmpty ? nil : descrizione,
                    tipo: tipoValue
                )
                graph.esami = graph.esami.map { $0.id == saved.id ? saved : $0 }
            } else {
                saved = try await service.createEsame(
                    patientId: graph.consulto.patientId,
                    consultoId: graph.consulto.id,
                    data: data,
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
