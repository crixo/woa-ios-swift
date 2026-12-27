import Foundation

struct Valutazione: Codable, Identifiable, Hashable {
    let id: Int
    let consultoId: Int
    let patientId: Int
    let strutturale: String?
    let cranioSacrale: String?
    let akOrtodontica: String?

    enum CodingKeys: String, CodingKey {
        case id = "ID"
        case consultoId = "ID_consulto"
        case patientId = "ID_paziente"
        case strutturale
        case cranioSacrale = "cranio_sacrale"
        case akOrtodontica = "ak_ortodontica"
    }
}
