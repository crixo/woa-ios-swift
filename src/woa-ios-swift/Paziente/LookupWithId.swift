import Foundation

struct LookupWithId: Decodable, Identifiable, Hashable {
    let id: Int
    let descrizione: String

    enum CodingKeys: String, CodingKey {
        case id = "ID"
        case descrizione
    }
}
