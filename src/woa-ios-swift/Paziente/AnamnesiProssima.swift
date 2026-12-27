import Foundation

struct AnamnesiProssima: Codable, Hashable {
    let patientId: Int
    let consultoId: Int
    let primaVolta: String?
    let tipologia: String?
    let localizzazione: String?
    let irradiazione: String?
    let periodoInsorgenza: String?
    let durata: String?
    let familiarita: String?
    let altreTerapie: String?
    let varie: String?

    enum CodingKeys: String, CodingKey {
        case patientId = "ID_paziente"
        case consultoId = "ID_consulto"
        case primaVolta = "prima_volta"
        case tipologia
        case localizzazione
        case irradiazione
        case periodoInsorgenza = "periodo_insorgenza"
        case durata
        case familiarita
        case altreTerapie = "altre_terapie"
        case varie
    }

    struct AnamnesiProssimaRequest: Encodable {
        let primaVolta: String?
        let tipologia: String?
        let localizzazione: String?
        let irradiazione: String?
        let periodoInsorgenza: String?
        let durata: String?
        let familiarita: String?
        let altreTerapie: String?
        let varie: String?

        enum CodingKeys: String, CodingKey {
            case primaVolta = "prima_volta"
            case tipologia
            case localizzazione
            case irradiazione
            case periodoInsorgenza = "periodo_insorgenza"
            case durata
            case familiarita
            case altreTerapie = "altre_terapie"
            case varie
        }
    }
}
