import Observation
import SwiftUI
import os

struct PazienteDetailView: View {
    @State private var viewModel: PazienteDetailViewModel
    @State private var showingPatientForm = false
    @State private var showingAnamnesiForm = false
    @State private var showingConsultoForm = false
    private let service: PazienteService
    private let patientID: Int

    init(service: PazienteService, patientID: Int) {
        self.service = service
        self.patientID = patientID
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
                    detailRow("paziente.detail.cognome", value: graph.paziente.cognome)
                    detailRow("paziente.detail.nome", value: graph.paziente.nome)
                    detailRow("paziente.detail.dataNascita", value: PatientDate.display(graph.paziente.dataNascita))
                }

                DisclosureGroup("paziente.detail.properties") {
                    detailRow("paziente.detail.id", value: String(graph.paziente.id))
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
                                AnamnesiRemotaFormView(
                                    service: service,
                                    patientID: patientID,
                                    anamnesi: anamnesi
                                ) {
                                    viewModel.updateAnamnesiRemota($0)
                                }
                            } label: {
                                VStack(alignment: .leading) {
                                    Text("paziente.detail.anamnesiRemote.entry \(anamnesi.id)")
                                    if let data = PatientDate.display(anamnesi.data) {
                                        Text(data)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                    }
                    Button("paziente.detail.anamnesiRemote.add") {
                        showingAnamnesiForm = true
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
                                    Text(PatientDate.display(consulto.data) ?? String(localized: "common.date.invalid"))
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    Button("paziente.detail.consulti.add") {
                        showingConsultoForm = true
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
        .toolbar {
            if viewModel.graph != nil && !viewModel.isLoading {
                ToolbarItem(placement: .primaryAction) {
                    Button("paziente.form.editTitle", systemImage: "pencil") {
                        showingPatientForm = true
                    }
                }
            }
        }
        .navigationDestination(isPresented: $showingPatientForm) {
            if let patient = viewModel.graph?.paziente {
                PazienteFormView(service: service, patient: patient) {
                    viewModel.updatePaziente($0)
                }
            }
        }
        .navigationDestination(isPresented: $showingAnamnesiForm) {
            AnamnesiRemotaFormView(service: service, patientID: patientID) {
                viewModel.addAnamnesiRemota($0)
            }
        }
        .navigationDestination(isPresented: $showingConsultoForm) {
            ConsultoCreateView(service: service, patientID: patientID) {
                viewModel.addConsulto($0)
            }
        }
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

    func addAnamnesiRemota(_ anamnesi: AnamnesiRemota) {
        guard let graph else {
            AppLogger.patients.error("Cannot add remote anamnesis without patient details")
            return
        }
        self.graph = PazienteGraph(
            paziente: graph.paziente,
            anamnesiRemote: graph.anamnesiRemote + [anamnesi],
            consulti: graph.consulti
        )
    }

    func updateAnamnesiRemota(_ anamnesi: AnamnesiRemota) {
        guard let graph else {
            AppLogger.patients.error("Cannot update remote anamnesis without patient details")
            return
        }
        self.graph = PazienteGraph(
            paziente: graph.paziente,
            anamnesiRemote: graph.anamnesiRemote.map { $0.id == anamnesi.id ? anamnesi : $0 },
            consulti: graph.consulti
        )
    }

    func updatePaziente(_ patient: Paziente) {
        guard let graph else {
            AppLogger.patients.error("Cannot update patient without patient details")
            return
        }
        self.graph = PazienteGraph(
            paziente: patient,
            anamnesiRemote: graph.anamnesiRemote,
            consulti: graph.consulti
        )
    }

    func addConsulto(_ consulto: Consulto) {
        guard let graph else {
            AppLogger.patients.error("Cannot add consultation without patient details")
            return
        }
        let consultationGraph = ConsultoGraph(
            consulto: consulto,
            esami: [],
            trattamenti: [],
            valutazioni: [],
            anamnesiProssima: nil
        )
        self.graph = PazienteGraph(
            paziente: graph.paziente,
            anamnesiRemote: graph.anamnesiRemote,
            consulti: graph.consulti + [consultationGraph]
        )
    }
}
