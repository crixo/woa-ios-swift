import SwiftUI

struct ConsultoDetailView: View {
    @State private var viewModel: ConsultoDetailViewModel
    private let service: PazienteService

    init(service: PazienteService, graph: ConsultoGraph) {
        self.service = service
        _viewModel = State(initialValue: ConsultoDetailViewModel(graph: graph))
    }

    private var graph: ConsultoGraph { viewModel.graph }

    var body: some View {
        List {
            Section("consulto.detail.header") {
                detailRow("consulto.detail.id", value: String(graph.consulto.id))
                detailRow("consulto.detail.data", value: PatientDate.display(graph.consulto.data))
                detailRow(
                    "consulto.detail.problemaIniziale",
                    value: graph.consulto.problemaIniziale,
                    accessibilityIdentifier: "consultation.detail.problem"
                )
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
                            graph: graph,
                            anamnesi: graph.anamnesiProssima
                        ) {
                            viewModel.saveAnamnesiProssima($0)
                        }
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

            DisclosureGroup("consulto.detail.esami") {
                if graph.esami.isEmpty {
                    Text("consulto.detail.esami.empty")
                } else {
                    ForEach(graph.esami) { esame in
                        NavigationLink {
                            EsameFormView(service: service, graph: graph, esame: esame) {
                                viewModel.saveEsame($0)
                            }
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
                NavigationLink {
                    EsameFormView(service: service, graph: graph, esame: nil) {
                        viewModel.saveEsame($0)
                    }
                } label: {
                    Label("consulto.detail.add", systemImage: "plus")
                }
            }

            DisclosureGroup("consulto.detail.trattamenti") {
                if graph.trattamenti.isEmpty {
                    Text("consulto.detail.trattamenti.empty")
                } else {
                    ForEach(graph.trattamenti) { trattamento in
                        NavigationLink {
                            TrattamentoFormView(
                                service: service,
                                graph: graph,
                                trattamento: trattamento
                            ) {
                                viewModel.saveTrattamento($0)
                            }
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
                NavigationLink {
                    TrattamentoFormView(
                        service: service,
                        graph: graph,
                        trattamento: nil
                    ) {
                        viewModel.saveTrattamento($0)
                    }
                } label: {
                    Label("consulto.detail.add", systemImage: "plus")
                }
            }

            DisclosureGroup("consulto.detail.valutazioni") {
                if graph.valutazioni.isEmpty {
                    Text("consulto.detail.valutazioni.empty")
                } else {
                    ForEach(graph.valutazioni) { valutazione in
                        NavigationLink {
                            ValutazioneFormView(
                                service: service,
                                graph: graph,
                                valutazione: valutazione
                            ) {
                                viewModel.saveValutazione($0)
                            }
                        } label: {
                            Text("consulto.detail.valutazione.entry \(valutazione.id)")
                        }
                        .accessibilityIdentifier(
                            "consultation.detail.evaluation.\(valutazione.id)"
                        )
                    }
                }
                NavigationLink {
                    ValutazioneFormView(
                        service: service,
                        graph: graph,
                        valutazione: nil
                    ) {
                        viewModel.saveValutazione($0)
                    }
                } label: {
                    Label("consulto.detail.add", systemImage: "plus")
                }
                .accessibilityIdentifier("consultation.detail.addEvaluation")
            }
            .accessibilityIdentifier("consultation.detail.evaluations")
        }
        .navigationTitle("consulto.detail.title")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                NavigationLink {
                    ConsultoFormView(
                        service: service,
                        consulto: graph.consulto
                    ) {
                        viewModel.updateConsulto($0)
                    }
                } label: {
                    Label("consulto.detail.edit", systemImage: "pencil")
                }
                .accessibilityIdentifier("consultation.detail.edit")
            }
        }
    }

    @ViewBuilder
    private func detailRow(
        _ label: LocalizedStringKey,
        value: String?,
        accessibilityIdentifier: String? = nil
    ) -> some View {
        if let value, !value.isEmpty {
            LabeledContent(label) {
                if let accessibilityIdentifier {
                    Text(value)
                        .accessibilityIdentifier(accessibilityIdentifier)
                } else {
                    Text(value)
                }
            }
        }
    }
}
