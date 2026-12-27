import Foundation

struct Consulto: Codable, Identifiable, Hashable {
    let id: Int
    let patientId: Int
    let data: String
    let problemaIniziale: String?

    enum CodingKeys: String, CodingKey {
        case id = "ID"
        case patientId = "ID_paziente"
        case data
        case problemaIniziale = "problema_iniziale"
    }
}
