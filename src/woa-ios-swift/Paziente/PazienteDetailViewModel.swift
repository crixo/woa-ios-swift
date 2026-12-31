import Observation
import os

@MainActor
@Observable
final class PazienteDetailViewModel {
    private let service: PazienteService
    private let patientID: Int

    private(set) var graph: PazienteGraph?
    private(set) var isLoading = false
    private(set) var errorMessage: String?

    init(service: PazienteService, patientID: Int, graph: PazienteGraph? = nil) {
        self.service = service
        self.patientID = patientID
        self.graph = graph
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
