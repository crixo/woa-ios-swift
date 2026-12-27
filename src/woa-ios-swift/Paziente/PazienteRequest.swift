import Foundation

struct PazienteRequest: Encodable {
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
        case cognome, nome, professione, indirizzo, citta, telefono, cellulare, prov, cap, email
        case dataNascita = "data_nascita"
    }
}
