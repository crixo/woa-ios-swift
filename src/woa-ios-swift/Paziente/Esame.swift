import Foundation

struct Esame: Codable, Identifiable, Hashable {
    let id: Int
    let consultoId: Int
    let patientId: Int
    let data: String?
    let descrizione: String?
    let tipo: Int

    enum CodingKeys: String, CodingKey {
        case id = "ID"
        case consultoId = "ID_consulto"
        case patientId = "ID_paziente"
        case data
        case descrizione
        case tipo
    }
}
