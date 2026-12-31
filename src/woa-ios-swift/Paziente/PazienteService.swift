import Foundation
import os

struct PazienteService {
    private let client: APIClient
    private let tokenProvider: @MainActor () async throws -> String

    init(client: APIClient, auth: GoogleAuthService) {
        self.client = client
        tokenProvider = { try await auth.getIDToken() }
    }

    init(client: APIClient, tokenProvider: @escaping @MainActor () async throws -> String) {
        self.client = client
        self.tokenProvider = tokenProvider
    }

    func requiredFields() async throws -> RequiredFieldsConfiguration {
        let token = try await tokenProvider()
        return try await client.send(
            RequiredFieldsConfiguration.self,
            path: "required-fields",
            token: token
        )
    }

    func lookupProvinces() async throws -> [LookupProvince] {
        let token = try await tokenProvider()
        let response = try await client.send(
            LookupResponse<LookupProvince>.self,
            path: "lookup/province",
            token: token
        )
        return response.data
    }

    func lookupAnamnesi() async throws -> [LookupWithId] {
        let token = try await tokenProvider()
        let response = try await client.send(
            LookupResponse<LookupWithId>.self,
            path: "lookup/anamnesi",
            token: token
        )
        return response.data
    }

    func lookupEsami() async throws -> [LookupWithId] {
        let token = try await tokenProvider()
        let response = try await client.send(
            LookupResponse<LookupWithId>.self,
            path: "lookup/esami",
            token: token
        )
        return response.data
    }

    func search(filter: String, page: Int = 1, limit: Int = 25) async throws -> [Paziente] {
        let token = try await tokenProvider()
        let response = try await client.send(
            CollectionResponse<Paziente>.self,
            path: "pazienti",
            queryItems: [
                URLQueryItem(name: "page", value: String(page)),
                URLQueryItem(name: "limit", value: String(limit)),
                URLQueryItem(name: "filter", value: filter)
            ],
            token: token
        )
        return response.data
    }

    func create(_ patient: PazienteRequest) async throws -> Paziente {
        let token = try await tokenProvider()
        let body = try JSONEncoder().encode(patient)
        return try await client.send(
            Paziente.self,
            path: "pazienti",
            method: "POST",
            body: body,
            token: token
        )
    }

    func update(id: Int, patient: PazienteRequest) async throws -> Paziente {
        let token = try await tokenProvider()
        let body = try JSONEncoder().encode(patient)
        return try await client.send(
            Paziente.self,
            path: "pazienti/\(id)",
            method: "PUT",
            body: body,
            token: token
        )
    }

    func patient(id: Int) async throws -> Paziente {
        let token = try await tokenProvider()
        return try await client.send(
            Paziente.self,
            path: "pazienti/\(id)",
            token: token
        )
    }

    func patientGraph(id: Int) async throws -> PazienteGraph {
        AppLogger.patients.info("Loading patient details from individual endpoints")
        do {
            let token = try await tokenProvider()
            let paziente = try await client.send(
                Paziente.self,
                path: "pazienti/\(id)",
                token: token
            )
            let anamnesiRemote = try await collection(
                AnamnesiRemota.self,
                path: "pazienti/\(id)/anamnesi-remote",
                token: token
            )
            let consulti = try await collection(
                Consulto.self,
                path: "pazienti/\(id)/consulti",
                token: token
            )
            var consultationDetails: [ConsultoGraph] = []
            for consulto in consulti {
                let path = "pazienti/\(id)/consulti/\(consulto.id)"
                let esami = try await collection(Esame.self, path: "\(path)/esami", token: token)
                let trattamenti = try await collection(
                    Trattamento.self, path: "\(path)/trattamenti", token: token
                )
                let valutazioni = try await collection(
                    Valutazione.self, path: "\(path)/valutazioni", token: token
                )
                let anamnesiProssime = try await collection(
                    AnamnesiProssima.self, path: "\(path)/anamnesi-prossime", token: token
                )
                guard anamnesiProssime.count <= 1 else {
                    throw PatientDetailsError.multipleNextAnamneses
                }
                consultationDetails.append(
                    ConsultoGraph(
                        consulto: consulto,
                        esami: esami,
                        trattamenti: trattamenti,
                        valutazioni: valutazioni,
                        anamnesiProssima: anamnesiProssime.first
                    )
                )
            }
            AppLogger.patients.info("Patient details loaded from individual endpoints")
            return PazienteGraph(
                paziente: paziente,
                anamnesiRemote: anamnesiRemote,
                consulti: consultationDetails
            )
        } catch {
            AppLogger.patients.error("Loading patient details from individual endpoints failed")
            throw error
        }
    }

    private func collection<Item: Decodable>(
        _ itemType: Item.Type,
        path: String,
        token: String
    ) async throws -> [Item] {
        var items: [Item] = []
        var page = 1
        let limit = 25
        while true {
            try Task.checkCancellation()
            let response = try await client.send(
                CollectionResponse<Item>.self,
                path: path,
                queryItems: [
                    URLQueryItem(name: "page", value: String(page)),
                    URLQueryItem(name: "limit", value: String(limit))
                ],
                token: token
            )
            guard response.page == page,
                  response.limit > 0,
                  response.limit <= limit,
                  response.data.count <= response.limit else {
                throw PatientDetailsError.invalidPagination
            }
            items.append(contentsOf: response.data)
            if response.data.count < response.limit {
                return items
            }
            page += 1
        }
    }

    func createAnamnesiRemota(patientId: Int, data: String?, tipo: Int, descrizione: String?) async throws -> AnamnesiRemota {
        let token = try await tokenProvider()
        let body = try JSONEncoder().encode(
            AnamnesiRemotaRequest(data: data, tipo: tipo, descrizione: descrizione)
        )
        return try await client.send(
            AnamnesiRemota.self,
            path: "pazienti/\(patientId)/anamnesi-remote",
            method: "POST",
            body: body,
            token: token
        )
    }

    func updateAnamnesiRemota(patientId: Int, anamnesiId: Int, data: String?, tipo: Int, descrizione: String?) async throws -> AnamnesiRemota {
        let token = try await tokenProvider()
        let body = try JSONEncoder().encode(
            AnamnesiRemotaRequest(data: data, tipo: tipo, descrizione: descrizione)
        )
        return try await client.send(
            AnamnesiRemota.self,
            path: "pazienti/\(patientId)/anamnesi-remote/\(anamnesiId)",
            method: "PUT",
            body: body,
            token: token
        )
    }

    func createConsulto(patientId: Int, data: String, problemaIniziale: String?) async throws -> Consulto {
        let token = try await tokenProvider()
        let body = try JSONEncoder().encode(
            ConsultoRequest(data: data, problemaIniziale: problemaIniziale)
        )
        return try await client.send(
            Consulto.self,
            path: "pazienti/\(patientId)/consulti",
            method: "POST",
            body: body,
            token: token
        )
    }

    func updateConsulto(patientId: Int, consultoId: Int, data: String, problemaIniziale: String?) async throws -> Consulto {
        let token = try await tokenProvider()
        let body = try JSONEncoder().encode(
            ConsultoRequest(data: data, problemaIniziale: problemaIniziale)
        )
        return try await client.send(
            Consulto.self,
            path: "pazienti/\(patientId)/consulti/\(consultoId)",
            method: "PUT",
            body: body,
            token: token
        )
    }

    func createEsame(patientId: Int, consultoId: Int, data: String?, descrizione: String?, tipo: Int) async throws -> Esame {
        let token = try await tokenProvider()
        let body = try JSONEncoder().encode(
            EsameRequest(data: data, descrizione: descrizione, tipo: tipo)
        )
        return try await client.send(
            Esame.self,
            path: "pazienti/\(patientId)/consulti/\(consultoId)/esami",
            method: "POST",
            body: body,
            token: token
        )
    }

    func updateEsame(patientId: Int, consultoId: Int, esameId: Int, data: String?, descrizione: String?, tipo: Int) async throws -> Esame {
        let token = try await tokenProvider()
        let body = try JSONEncoder().encode(
            EsameRequest(data: data, descrizione: descrizione, tipo: tipo)
        )
        return try await client.send(
            Esame.self,
            path: "pazienti/\(patientId)/consulti/\(consultoId)/esami/\(esameId)",
            method: "PUT",
            body: body,
            token: token
        )
    }

    func createTrattamento(patientId: Int, consultoId: Int, data: String?, descrizione: String?) async throws -> Trattamento {
        let token = try await tokenProvider()
        let body = try JSONEncoder().encode(
            TrattamentoRequest(data: data, descrizione: descrizione)
        )
        return try await client.send(
            Trattamento.self,
            path: "pazienti/\(patientId)/consulti/\(consultoId)/trattamenti",
            method: "POST",
            body: body,
            token: token
        )
    }

    func updateTrattamento(patientId: Int, consultoId: Int, trattamentoId: Int, data: String?, descrizione: String?) async throws -> Trattamento {
        let token = try await tokenProvider()
        let body = try JSONEncoder().encode(
            TrattamentoRequest(data: data, descrizione: descrizione)
        )
        return try await client.send(
            Trattamento.self,
            path: "pazienti/\(patientId)/consulti/\(consultoId)/trattamenti/\(trattamentoId)",
            method: "PUT",
            body: body,
            token: token
        )
    }

    func createValutazione(patientId: Int, consultoId: Int, strutturale: String?, cranioSacrale: String?, akOrtodontica: String?) async throws -> Valutazione {
        let token = try await tokenProvider()
        let body = try JSONEncoder().encode(
            ValutazioneRequest(
                strutturale: strutturale,
                cranioSacrale: cranioSacrale,
                akOrtodontica: akOrtodontica
            )
        )
        return try await client.send(
            Valutazione.self,
            path: "pazienti/\(patientId)/consulti/\(consultoId)/valutazioni",
            method: "POST",
            body: body,
            token: token
        )
    }

    func updateValutazione(patientId: Int, consultoId: Int, valutazioneId: Int, strutturale: String?, cranioSacrale: String?, akOrtodontica: String?) async throws -> Valutazione {
        let token = try await tokenProvider()
        let body = try JSONEncoder().encode(
            ValutazioneRequest(
                strutturale: strutturale,
                cranioSacrale: cranioSacrale,
                akOrtodontica: akOrtodontica
            )
        )
        return try await client.send(
            Valutazione.self,
            path: "pazienti/\(patientId)/consulti/\(consultoId)/valutazioni/\(valutazioneId)",
            method: "PUT",
            body: body,
            token: token
        )
    }

    func saveAnamnesiProssima(patientId: Int, consultoId: Int, exists: Bool, anamnesi: AnamnesiProssima.AnamnesiProssimaRequest) async throws -> AnamnesiProssima {
        let token = try await tokenProvider()
        let body = try JSONEncoder().encode(anamnesi)
        return try await client.send(
            AnamnesiProssima.self,
            path: "pazienti/\(patientId)/consulti/\(consultoId)/anamnesi-prossime",
            method: exists ? "PUT" : "POST",
            body: body,
            token: token
        )
    }
}

private struct CollectionResponse<Item: Decodable>: Decodable {
    let data: [Item]
    let page: Int
    let limit: Int
}

private struct LookupResponse<Item: Decodable>: Decodable {
    let data: [Item]
}

private enum PatientDetailsError: LocalizedError {
    case invalidPagination
    case multipleNextAnamneses

    var errorDescription: String? {
        String(localized: "paziente.detail.loadError")
    }
}

private struct AnamnesiRemotaRequest: Encodable {
    let data: String?
    let tipo: Int
    let descrizione: String?
}

private struct ConsultoRequest: Encodable {
    let data: String
    let problemaIniziale: String?

    enum CodingKeys: String, CodingKey {
        case data
        case problemaIniziale = "problema_iniziale"
    }
}

private struct EsameRequest: Encodable {
    let data: String?
    let descrizione: String?
    let tipo: Int
}

private struct TrattamentoRequest: Encodable {
    let data: String?
    let descrizione: String?
}

private struct ValutazioneRequest: Encodable {
    let strutturale: String?
    let cranioSacrale: String?
    let akOrtodontica: String?

    enum CodingKeys: String, CodingKey {
        case strutturale
        case cranioSacrale = "cranio_sacrale"
        case akOrtodontica = "ak_ortodontica"
    }
}
