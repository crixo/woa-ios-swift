import Foundation

struct PazienteGraph: Decodable {
    let paziente: Paziente
    let anamnesiRemote: [AnamnesiRemota]
    let consulti: [Consulto]

    enum CodingKeys: String, CodingKey {
        case paziente
        case anamnesiRemote = "anamnesi-remote"
        case consulti
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        paziente = try container.decode(Paziente.self, forKey: .paziente)
        anamnesiRemote = try container.decodeIfPresent([AnamnesiRemota].self, forKey: .anamnesiRemote) ?? []

        let consultiEntries = try container.decodeIfPresent([ConsultoEntry].self, forKey: .consulti) ?? []
        consulti = consultiEntries.map(\.consulto)
    }
}

private struct ConsultoEntry: Decodable {
    let consulto: Consulto
}
