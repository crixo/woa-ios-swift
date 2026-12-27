import SwiftUI
import os

struct ConsultoDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var graph: ConsultoGraph
    private let service: PazienteService

    init(service: PazienteService, graph: ConsultoGraph) {
        self.service = service
        _graph = State(initialValue: graph)
    }

    var body: some View {
        List {
            Section("consulto.detail.header") {
                detailRow("consulto.detail.id", value: String(graph.consulto.id))
                detailRow("consulto.detail.data", value: graph.consulto.data)
                detailRow("consulto.detail.problemaIniziale", value: graph.consulto.problemaIniziale)
            }

            DisclosureGroup {
                if let anamnesi = graph.anamnesiProssima {
                    detailRow("consulto.detail.primaVolta", value: anamnesi.primaVolta)
                    detailRow("consulto.detail.tipologia", value: anamnesi.tipologia)
                    detailRow("consulto.detail.localizzazione", value: anamnesi.localizzazione)
                    detailRow("consulto.detail.irradiazione", value: anamnesi.irradiazione)
                    detailRow("consulto.detail.periodoInsorgenza", value: anamnesi.periodoInsorgenza)
                    detailRow("consulto.detail.durata", value: anamnesi.durata)
                    detailRow("consulto.detail.familiarita", value: anamnesi.familiarita)
                    detailRow("consulto.detail.altreTerapie", value: anamnesi.altreTerapie)
                    detailRow("consulto.detail.varie", value: anamnesi.varie)
                } else {
                    Text("consulto.detail.anamnesiProssima.empty")
                }
            } label: {
                HStack {
                    Text("consulto.detail.anamnesiProssima")
                    Spacer()
                    NavigationLink {
                        AnamnesiProssimaFormView(
                            service: service,
                            graph: $graph,
                            anamnesi: graph.anamnesiProssima
                        )
                    } label: {
                        Label(
                            graph.anamnesiProssima == nil
                                ? "consulto.detail.add"
                                : "consulto.detail.edit",
                            systemImage: graph.anamnesiProssima == nil ? "plus" : "pencil"
                        )
                    }
                }
            }

            DisclosureGroup {
                if graph.esami.isEmpty {
                    Text("consulto.detail.esami.empty")
                } else {
                    ForEach(graph.esami) { esame in
                        NavigationLink {
                            EsameFormView(service: service, graph: $graph, esame: esame)
                        } label: {
                            VStack(alignment: .leading) {
                                Text("consulto.detail.esame.entry \(esame.id)")
                                if let descrizione = esame.descrizione, !descrizione.isEmpty {
                                    Text(descrizione).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
            } label: {
                HStack {
                    Text("consulto.detail.esami")
                    Spacer()
                    NavigationLink {
                        EsameFormView(service: service, graph: $graph, esame: nil)
                    } label: {
                        Label("consulto.detail.add", systemImage: "plus")
                    }
                }
            }

            DisclosureGroup {
                if graph.trattamenti.isEmpty {
                    Text("consulto.detail.trattamenti.empty")
                } else {
                    ForEach(graph.trattamenti) { trattamento in
                        NavigationLink {
                            TrattamentoFormView(service: service, graph: $graph, trattamento: trattamento)
                        } label: {
                            VStack(alignment: .leading) {
                                Text("consulto.detail.trattamento.entry \(trattamento.id)")
                                if let descrizione = trattamento.descrizione, !descrizione.isEmpty {
                                    Text(descrizione).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
            } label: {
                HStack {
                    Text("consulto.detail.trattamenti")
                    Spacer()
                    NavigationLink {
                        TrattamentoFormView(service: service, graph: $graph, trattamento: nil)
                    } label: {
                        Label("consulto.detail.add", systemImage: "plus")
                    }
                }
            }

            DisclosureGroup {
                if graph.valutazioni.isEmpty {
                    Text("consulto.detail.valutazioni.empty")
                } else {
                    ForEach(graph.valutazioni) { valutazione in
                        NavigationLink {
                            ValutazioneFormView(service: service, graph: $graph, valutazione: valutazione)
                        } label: {
                            Text("consulto.detail.valutazione.entry \(valutazione.id)")
                        }
                    }
                }
            } label: {
                HStack {
                    Text("consulto.detail.valutazioni")
                    Spacer()
                    NavigationLink {
                        ValutazioneFormView(service: service, graph: $graph, valutazione: nil)
                    } label: {
                        Label("consulto.detail.add", systemImage: "plus")
                    }
                }
            }
        }
        .navigationTitle("consulto.detail.title")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("consulto.detail.back", systemImage: "chevron.left") {
                    dismiss()
                }
            }
            ToolbarItem(placement: .primaryAction) {
                NavigationLink {
                    ConsultoFormView(
                        service: service,
                        graph: $graph,
                        consulto: graph.consulto
                    )
                } label: {
                    Label("consulto.detail.edit", systemImage: "pencil")
                }
            }
        }
    }

    @ViewBuilder
    private func detailRow(_ label: LocalizedStringKey, value: String?) -> some View {
        if let value, !value.isEmpty {
            LabeledContent(label, value: value)
        }
    }
}
