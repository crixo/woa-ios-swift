import Foundation

enum PazienteUITestService {
    @MainActor
    static func make() -> PazienteService {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [PazienteUITestURLProtocol.self]
        let session = URLSession(configuration: configuration)
        let client = APIClient(baseURL: "https://ui-test.invalid", session: session)
        return PazienteService(client: client, tokenProvider: { "ui-test-token" })
    }
}

private final class PazienteUITestURLProtocol: URLProtocol {
    nonisolated override class func canInit(with request: URLRequest) -> Bool { true }

    nonisolated override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    nonisolated override func startLoading() {
        do {
            let body = try responseBody(for: request)
            guard let url = request.url,
                  let response = HTTPURLResponse(
                    url: url,
                    statusCode: 200,
                    httpVersion: nil,
                    headerFields: nil
                  ) else {
                throw URLError(.badServerResponse)
            }
            let data = try JSONSerialization.data(withJSONObject: body)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    nonisolated override func stopLoading() {}

    nonisolated private func responseBody(for request: URLRequest) throws -> [String: Any] {
        guard let url = request.url else {
            throw URLError(.badURL)
        }
        guard url.host == "ui-test.invalid" else {
            throw URLError(.unsupportedURL)
        }

        switch (url.path, request.httpMethod ?? "GET") {
        case ("/required-fields", "GET"):
            return [
                "data": [
                    ["entity": "paziente", "field": "nome"],
                    ["entity": "paziente", "field": "cognome"],
                    ["entity": "consulto", "field": "problema_iniziale"],
                    ["entity": "valutazione", "field": "strutturale"],
                    ["entity": "valutazione", "field": "cranio_sacrale"],
                    ["entity": "valutazione", "field": "ak_ortodontica"]
                ]
            ]
        case ("/lookup/province", "GET"):
            return ["data": [["sigla": "RM", "descrizione": "Roma"]]]
        case ("/pazienti", "GET"):
            return collection([patientResponse])
        case ("/pazienti/17", "GET"):
            return patientResponse
        case ("/pazienti/17/anamnesi-remote", "GET"):
            return collection([])
        case ("/pazienti/17/consulti", "GET"):
            return collection([consultationResponse])
        case ("/pazienti/17/consulti/23/esami", "GET"),
             ("/pazienti/17/consulti/23/trattamenti", "GET"),
             ("/pazienti/17/consulti/23/valutazioni", "GET"),
             ("/pazienti/17/consulti/23/anamnesi-prossime", "GET"):
            return collection([])
        case ("/pazienti/17", "PUT"):
            var patient = patientResponse
            for (key, value) in try requestBody(for: request) {
                patient[key] = value
            }
            return patient
        case ("/pazienti/17/consulti/23", "PUT"):
            let payload = try requestBody(for: request)
            return [
                "ID": 23,
                "ID_paziente": 17,
                "data": payload["data"] ?? "2026-01-11T09:00:00Z",
                "problema_iniziale": payload["problema_iniziale"] ?? NSNull()
            ]
        case ("/pazienti/17/consulti/23/valutazioni", "POST"):
            let payload = try requestBody(for: request)
            return [
                "ID": 33,
                "ID_consulto": 23,
                "ID_paziente": 17,
                "strutturale": payload["strutturale"] ?? NSNull(),
                "cranio_sacrale": payload["cranio_sacrale"] ?? NSNull(),
                "ak_ortodontica": payload["ak_ortodontica"] ?? NSNull()
            ]
        default:
            throw URLError(.unsupportedURL)
        }
    }

    nonisolated private func requestBody(for request: URLRequest) throws -> [String: Any] {
        guard let data = request.httpBody,
              let payload = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw URLError(.cannotDecodeContentData)
        }
        return payload
    }

    nonisolated private func collection(_ data: [[String: Any]]) -> [String: Any] {
        ["data": data, "page": 1, "limit": 25]
    }

    nonisolated private var patientResponse: [String: Any] {
        [
            "ID": 17,
            "nome": "Ada",
            "cognome": "Bianchi",
            "professione": NSNull(),
            "indirizzo": NSNull(),
            "citta": "Roma",
            "telefono": NSNull(),
            "cellulare": NSNull(),
            "prov": NSNull(),
            "cap": NSNull(),
            "email": NSNull(),
            "data_nascita": NSNull()
        ]
    }

    nonisolated private var consultationResponse: [String: Any] {
        [
            "ID": 23,
            "ID_paziente": 17,
            "data": "2026-01-11T09:00:00Z",
            "problema_iniziale": "Dolore cervicale"
        ]
    }
}
