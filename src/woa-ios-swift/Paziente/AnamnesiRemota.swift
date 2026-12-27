import Foundation

struct AnamnesiRemota: Decodable, Identifiable, Hashable {
    let id: Int
    let patientId: Int
    let data: String?
    let tipo: Int
    let descrizione: String?

    enum CodingKeys: String, CodingKey {
        case id = "ID"
        case patientId = "ID_paziente"
        case data
        case tipo
        case descrizione
    }
}
