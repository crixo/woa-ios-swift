import SwiftUI

struct AnamnesiProssimaFormView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: AnamnesiProssimaFormViewModel
    private let onSave: (AnamnesiProssima) -> Void

    init(
        service: PazienteService,
        graph: ConsultoGraph,
        anamnesi: AnamnesiProssima?,
        onSave: @escaping (AnamnesiProssima) -> Void
    ) {
        _viewModel = State(
            initialValue: AnamnesiProssimaFormViewModel(
                service: service,
                graph: graph,
                anamnesi: anamnesi
            )
        )
        self.onSave = onSave
    }

    var body: some View {
        Form {
            requiredTextField(
                "consulto.anamnesiProssima.primaVolta",
                field: "prima_volta",
                value: $viewModel.primaVolta
            )
            requiredTextField(
                "consulto.anamnesiProssima.tipologia",
                field: "tipologia",
                value: $viewModel.tipologia
            )
            requiredTextField(
                "consulto.anamnesiProssima.localizzazione",
                field: "localizzazione",
                value: $viewModel.localizzazione
            )
            requiredTextField(
                "consulto.anamnesiProssima.irradiazione",
                field: "irradiazione",
                value: $viewModel.irradiazione
            )
            requiredTextField(
                "consulto.anamnesiProssima.periodoInsorgenza",
                field: "periodo_insorgenza",
                value: $viewModel.periodoInsorgenza
            )
            requiredTextField(
                "consulto.anamnesiProssima.durata",
                field: "durata",
                value: $viewModel.durata
            )
            requiredTextField(
                "consulto.anamnesiProssima.familiarita",
                field: "familiarita",
                value: $viewModel.familiarita
            )
            requiredTextField(
                "consulto.anamnesiProssima.altreTerapie",
                field: "altre_terapie",
                value: $viewModel.altreTerapie
            )
            requiredTextField(
                "consulto.anamnesiProssima.varie",
                field: "varie",
                value: $viewModel.varie
            )
        }
        .navigationTitle(
            viewModel.isEditing
                ? "consulto.anamnesiProssima.editTitle"
                : "consulto.anamnesiProssima.addTitle"
        )
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("common.save") { Task { await save() } }
                    .disabled(!viewModel.canSave || viewModel.isSaving)
            }
        }
        .alert(
            "common.error",
            isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            )
        ) {
            Button("common.ok", role: .cancel) {}
        } message: {
            if let errorMessage = viewModel.errorMessage { Text(errorMessage) }
        }
        .task {
            await viewModel.loadRequiredFields()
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
            if viewModel.requiredFields.isRequired(entity: "anamnesi_prossima", field: field) {
                Text("*")
            }
        }
    }

    private func save() async {
        if let saved = await viewModel.save() {
            onSave(saved)
            dismiss()
        }
    }
}
