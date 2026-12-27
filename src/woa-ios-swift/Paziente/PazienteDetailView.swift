import Observation
import SwiftUI
import os

struct PazienteDetailView: View {
    @State private var viewModel: PazienteDetailViewModel
    private let service: PazienteService

    init(service: PazienteService, patientID: Int) {
        self.service = service
        _viewModel = State(
            initialValue: PazienteDetailViewModel(service: service, patientID: patientID)
        )
    }

    var body: some View {
        List {
            if viewModel.isLoading {
                ProgressView("paziente.detail.loading")
            } else if let graph = viewModel.graph {
                Section("paziente.detail.header") {
                    detailRow("paziente.detail.id", value: String(graph.paziente.id))
                    detailRow("paziente.detail.cognome", value: graph.paziente.cognome)
                    detailRow("paziente.detail.nome", value: graph.paziente.nome)
                    detailRow("paziente.detail.dataNascita", value: graph.paziente.dataNascita)
                }

                DisclosureGroup("paziente.detail.properties") {
                    detailRow("paziente.detail.professione", value: graph.paziente.professione)
                    detailRow("paziente.detail.indirizzo", value: graph.paziente.indirizzo)
                    detailRow("paziente.detail.citta", value: graph.paziente.citta)
                    detailRow("paziente.detail.prov", value: graph.paziente.prov)
                    detailRow("paziente.detail.cap", value: graph.paziente.cap)
                    detailRow("paziente.detail.telefono", value: graph.paziente.telefono)
                    detailRow("paziente.detail.cellulare", value: graph.paziente.cellulare)
                    detailRow("paziente.detail.email", value: graph.paziente.email)
                }

                DisclosureGroup("paziente.detail.anamnesiRemote") {
                    if graph.anamnesiRemote.isEmpty {
                        Text("paziente.detail.anamnesiRemote.empty")
                    } else {
                        ForEach(graph.anamnesiRemote) { anamnesi in
                            NavigationLink {
                                Text("paziente.detail.anamnesiRemote.placeholder")
                            } label: {
                                VStack(alignment: .leading) {
                                    Text("paziente.detail.anamnesiRemote.entry \(anamnesi.id)")
                                    if let data = anamnesi.data, !data.isEmpty {
                                        Text(data)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                    }
                }

                DisclosureGroup("paziente.detail.consulti") {
                    if graph.consulti.isEmpty {
                        Text("paziente.detail.consulti.empty")
                    } else {
                        ForEach(graph.consulti) { consultationGraph in
                            let consulto = consultationGraph.consulto
                            NavigationLink {
                                ConsultoDetailView(
                                    service: service,
                                    graph: consultationGraph
                                )
                            } label: {
                                VStack(alignment: .leading) {
                                    Text("paziente.detail.consulti.entry \(consulto.id)")
                                    Text(consulto.data)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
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

    private(set) var graph: PazienteGraph?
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
            graph = try await service.patientGraph(id: patientID)
            AppLogger.patients.info("Patient details graph loaded")
        } catch {
            AppLogger.patients.error("Loading patient details failed")
            errorMessage = String(localized: "paziente.detail.loadError")
        }
    }
}
