import Observation

@MainActor
@Observable
final class ConsultoDetailViewModel {
    private(set) var graph: ConsultoGraph

    init(graph: ConsultoGraph) {
        self.graph = graph
    }

    func updateConsulto(_ consulto: Consulto) {
        graph.consulto = consulto
    }

    func saveEsame(_ esame: Esame) {
        if let index = graph.esami.firstIndex(where: { $0.id == esame.id }) {
            graph.esami[index] = esame
        } else {
            graph.esami.append(esame)
        }
    }

    func saveTrattamento(_ trattamento: Trattamento) {
        if let index = graph.trattamenti.firstIndex(where: { $0.id == trattamento.id }) {
            graph.trattamenti[index] = trattamento
        } else {
            graph.trattamenti.append(trattamento)
        }
    }

    func saveValutazione(_ valutazione: Valutazione) {
        if let index = graph.valutazioni.firstIndex(where: { $0.id == valutazione.id }) {
            graph.valutazioni[index] = valutazione
        } else {
            graph.valutazioni.append(valutazione)
        }
    }

    func saveAnamnesiProssima(_ anamnesi: AnamnesiProssima) {
        graph.anamnesiProssima = anamnesi
    }
}
