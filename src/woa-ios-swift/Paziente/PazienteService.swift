import Foundation

struct PazienteService {
    private let client: APIClient
    private let auth: GoogleAuthService

    init(client: APIClient, auth: GoogleAuthService) {
        self.client = client
        self.auth = auth
    }

    func search(filter: String, page: Int = 1, limit: Int = 25) async throws -> [Paziente] {
        let token = try await auth.getIDToken()
        let response = try await client.send(
            PazienteSearchResponse.self,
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

    func create(nome: String, cognome: String) async throws -> Paziente {
        let token = try await auth.getIDToken()
        let body = try JSONEncoder().encode(
            PazienteCreateRequest(cognome: cognome, nome: nome)
        )
        return try await client.send(
            Paziente.self,
            path: "pazienti",
            method: "POST",
            body: body,
            token: token
        )
    }

    func patient(id: Int) async throws -> Paziente {
        let token = try await auth.getIDToken()
        return try await client.send(
            Paziente.self,
            path: "pazienti/\(id)",
            token: token
        )
    }

    func patientGraph(id: Int) async throws -> PazienteGraph {
        let token = try await auth.getIDToken()
        return try await client.send(
            PazienteGraph.self,
            path: "pazienti/\(id)/graph",
            token: token
        )
    }
}

private struct PazienteSearchResponse: Decodable {
    let data: [Paziente]
    let page: Int
    let limit: Int
}

private struct PazienteCreateRequest: Encodable {
    let cognome: String
    let nome: String
}
