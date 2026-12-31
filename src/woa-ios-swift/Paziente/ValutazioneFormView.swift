import SwiftUI

struct ValutazioneFormView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: ValutazioneFormViewModel
    private let onSave: (Valutazione) -> Void

    init(
        service: PazienteService,
        graph: ConsultoGraph,
        valutazione: Valutazione?,
        onSave: @escaping (Valutazione) -> Void
    ) {
        _viewModel = State(
            initialValue: ValutazioneFormViewModel(
                service: service,
                graph: graph,
                valutazione: valutazione
            )
        )
        self.onSave = onSave
    }

    var body: some View {
        Form {
            requiredTextField(
                "consulto.valutazione.strutturale",
                field: "strutturale",
                value: $viewModel.strutturale
            )
            requiredTextField(
                "consulto.valutazione.cranioSacrale",
                field: "cranio_sacrale",
                value: $viewModel.cranioSacrale
            )
            requiredTextField(
                "consulto.valutazione.akOrtodontica",
                field: "ak_ortodontica",
                value: $viewModel.akOrtodontica
            )
        }
        .navigationTitle(
            viewModel.isEditing
                ? "consulto.valutazione.editTitle"
                : "consulto.valutazione.addTitle"
        )
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("common.save") { Task { await save() } }
                    .accessibilityIdentifier("form.save")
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
                .accessibilityIdentifier("evaluation.form.\(field)")
            if viewModel.requiredFields.isRequired(entity: "valutazione", field: field) {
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
