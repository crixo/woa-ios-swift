import Observation
import SwiftUI
import os

struct PazienteDetailView: View {
    @State private var viewModel: PazienteDetailViewModel

    init(service: PazienteService, patientID: Int) {
        _viewModel = State(
            initialValue: PazienteDetailViewModel(service: service, patientID: patientID)
        )
    }

    var body: some View {
        List {
            if viewModel.isLoading {
                ProgressView("paziente.detail.loading")
            } else if let patient = viewModel.patient {
                Section {
                    Text("\(patient.nome) \(patient.cognome)")
                }
                Section("paziente.detail.contact") {
                    detailRow("paziente.detail.professione", value: patient.professione)
                    detailRow("paziente.detail.indirizzo", value: patient.indirizzo)
                    detailRow("paziente.detail.citta", value: patient.citta)
                    detailRow("paziente.detail.prov", value: patient.prov)
                    detailRow("paziente.detail.cap", value: patient.cap)
                    detailRow("paziente.detail.telefono", value: patient.telefono)
                    detailRow("paziente.detail.cellulare", value: patient.cellulare)
                    detailRow("paziente.detail.email", value: patient.email)
                    detailRow("paziente.detail.dataNascita", value: patient.dataNascita)
                }
            } else if viewModel.errorMessage != nil {
                ContentUnavailableView {
                    Label("paziente.detail.loadError", systemImage: "exclamationmark.triangle")
                } description: {
                    Text("paziente.detail.loadErrorDescription")
                } actions: {
                    Button("common.retry") {
                        Task { await viewModel.load() }
                    }
                }
            }
        }
        .navigationTitle("paziente.detail.title")
        .task {
            await viewModel.load()
        }
    }

    @ViewBuilder
    private func detailRow(_ label: LocalizedStringKey, value: String?) -> some View {
        if let value, !value.isEmpty {
            LabeledContent(label, value: value)
        }
    }
}

#Preview {
    NavigationStack {
        PazienteDetailView(
            service: PazienteService(
                client: APIClient(baseURL: "http://localhost:8787"),
                auth: GoogleAuthService()
            ),
            patientID: 1
        )
    }
}

@MainActor
@Observable
private final class PazienteDetailViewModel {
    private let service: PazienteService
    private let patientID: Int

    private(set) var patient: Paziente?
    private(set) var isLoading = false
    private(set) var errorMessage: String?

    init(service: PazienteService, patientID: Int) {
        self.service = service
        self.patientID = patientID
    }

    func load() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            patient = try await service.patient(id: patientID)
            AppLogger.patients.info("Patient details loaded")
        } catch {
            AppLogger.patients.error("Loading patient details failed")
            errorMessage = String(localized: "paziente.detail.loadError")
        }
    }
}
