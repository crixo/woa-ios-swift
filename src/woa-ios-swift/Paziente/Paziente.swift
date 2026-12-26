import Foundation

struct Paziente: Decodable, Identifiable, Hashable {
    let id: Int
    let cognome: String
    let nome: String
    let professione: String?
    let indirizzo: String?
    let citta: String?
    let telefono: String?
    let cellulare: String?
    let prov: String?
    let cap: String?
    let email: String?
    let dataNascita: String?

    enum CodingKeys: String, CodingKey {
        case id = "ID"
        case cognome
        case nome
        case professione
        case indirizzo
        case citta
        case telefono
        case cellulare
        case prov
        case cap
        case email
        case dataNascita = "data_nascita"
    }
}
