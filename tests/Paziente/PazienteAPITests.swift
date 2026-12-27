import Foundation
import XCTest
@testable import woa_ios_swift

final class PazienteAPITests: XCTestCase {
    @MainActor
    func testSearchRequestUsesFilterQueryAndBearerToken() throws {
        let client = APIClient(baseURL: "https://api.example.test")
        let request = try client.makeRequest(
            path: "pazienti",
            method: "GET",
            queryItems: [
                URLQueryItem(name: "page", value: "1"),
                URLQueryItem(name: "limit", value: "25"),
                URLQueryItem(name: "filter", value: "Ada Bianchi")
            ],
            body: nil,
            token: "test-token"
        )

        guard let requestURL = request.url,
              let components = URLComponents(url: requestURL, resolvingAgainstBaseURL: false)
        else {
            XCTFail("Expected a valid patient search URL")
            return
        }

        XCTAssertEqual(components.path, "/pazienti")
        XCTAssertEqual(
            components.queryItems?.first(where: { $0.name == "filter" })?.value,
            "Ada Bianchi"
        )
        XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer test-token")
    }

    @MainActor
    func testPatientDecodesTheOpenAPIFieldNames() throws {
        let json = """
        {
          "ID": 17,
          "cognome": "Bianchi",
          "nome": "Ada",
          "professione": null,
          "indirizzo": null,
          "citta": "Roma",
          "telefono": null,
          "cellulare": null,
          "prov": null,
          "cap": null,
          "email": null,
          "data_nascita": "1980-02-03"
        }
        """

        let patient = try JSONDecoder().decode(Paziente.self, from: Data(json.utf8))

        XCTAssertEqual(patient.id, 17)
        XCTAssertEqual(patient.nome, "Ada")
        XCTAssertEqual(patient.cognome, "Bianchi")
        XCTAssertEqual(patient.citta, "Roma")
        XCTAssertEqual(patient.dataNascita, "1980-02-03")
    }

    @MainActor
    func testPatientDatesDisplayInDayMonthYearFormat() throws {
        let utc = try XCTUnwrap(TimeZone(secondsFromGMT: 0))
        XCTAssertEqual(PatientDate.display("1980-02-03", timeZone: utc), "03/02/1980")
        XCTAssertEqual(PatientDate.display("2026-01-11T09:00:00Z", timeZone: utc), "11/01/2026")
        XCTAssertEqual(PatientDate.display("2026-01-11T09:00:00.000Z", timeZone: utc), "11/01/2026")
        XCTAssertEqual(PatientDate.display("2026-01-11T09:00:00+02:00", timeZone: utc), "11/01/2026")
        XCTAssertNil(PatientDate.display(nil, timeZone: utc))
    }

    @MainActor
    func testPatientDateParsingRejectsInvalidDatesAndUsesLocalDayForTimestamps() throws {
        let utc = try XCTUnwrap(TimeZone(secondsFromGMT: 0))
        let easternTime = try XCTUnwrap(TimeZone(secondsFromGMT: 14 * 60 * 60))
        XCTAssertNil(PatientDate.parse("2026-02-30", timeZone: utc))
        XCTAssertNil(PatientDate.parse("not-a-date", timeZone: utc))
        XCTAssertEqual(
            PatientDate.display("not-a-date", timeZone: utc),
            String(localized: "common.date.invalid")
        )
        XCTAssertEqual(
            PatientDate.display("2025-12-31T12:30:00Z", timeZone: easternTime),
            "01/01/2026"
        )
        XCTAssertEqual(PatientDate.display("1980-02-03", timeZone: easternTime), "03/02/1980")
    }

    func testAnamnesiProssimaRequestEncodesTheOpenAPIFieldNames() throws {
        let request = AnamnesiProssima.AnamnesiProssimaRequest(
            primaVolta: "Ieri",
            tipologia: nil,
            localizzazione: "Cervicale",
            irradiazione: nil,
            periodoInsorgenza: "Mattina",
            durata: nil,
            familiarita: nil,
            altreTerapie: "Terapia",
            varie: nil
        )

        let data = try JSONEncoder().encode(request)
        let fields = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: String])
        XCTAssertEqual(fields, [
            "prima_volta": "Ieri",
            "localizzazione": "Cervicale",
            "periodo_insorgenza": "Mattina",
            "altre_terapie": "Terapia"
        ])
    }

    @MainActor
    func testPatientDetailsUseIndividualEndpointsAndLoadAllCollectionPages() async throws {
        let session = makeDetailsSession()
        defer { session.invalidateAndCancel() }
        let service = PazienteService(
            client: APIClient(baseURL: "https://details.example.test", session: session),
            tokenProvider: { "test-token" }
        )
        let graph = try await service.patientGraph(id: 17)
        XCTAssertEqual(graph.paziente.id, 17)
        XCTAssertEqual(graph.paziente.nome, "Ada")
        XCTAssertEqual(graph.anamnesiRemote.map(\.id), Array(1...26))
        XCTAssertEqual(graph.consulti.map(\.id), Array(1...26))
        let consultation = try XCTUnwrap(graph.consulti.first)
        XCTAssertEqual(consultation.consulto.problemaIniziale, "Dolore cervicale")
        XCTAssertEqual(consultation.esami.map(\.id), Array(1...26))
        XCTAssertEqual(consultation.esami.first?.tipo, 1)
        XCTAssertEqual(consultation.trattamenti.map(\.id), Array(1...26))
        XCTAssertEqual(consultation.valutazioni.map(\.id), Array(1...26))
        XCTAssertEqual(consultation.valutazioni.first?.cranioSacrale, "Valutazione")
        XCTAssertEqual(consultation.anamnesiProssima?.localizzazione, "Cervicale")
        XCTAssertNil(graph.consulti.last?.anamnesiProssima)
    }

    @MainActor
    func testPatientDetailsHandleEmptyCollections() async throws {
        let session = makeDetailsSession()
        defer { session.invalidateAndCancel() }
        let service = PazienteService(
            client: APIClient(baseURL: "https://empty.example.test", session: session),
            tokenProvider: { "test-token" }
        )
        let graph = try await service.patientGraph(id: 17)
        XCTAssertTrue(graph.anamnesiRemote.isEmpty)
        XCTAssertTrue(graph.consulti.isEmpty)
    }

    @MainActor
    func testCreatePatientDetailsUsesDocumentedRequestsAndDecodesResponses() async throws {
        let session = makeCreationSession()
        defer { session.invalidateAndCancel() }
        let service = PazienteService(
            client: APIClient(baseURL: "https://create.example.test", session: session),
            tokenProvider: { "test-token" }
        )

        let anamnesi = try await service.createAnamnesiRemota(
            patientId: 17,
            data: "2026-01-11T09:00:00Z",
            tipo: 2,
            descrizione: "Descrizione"
        )
        XCTAssertEqual(anamnesi.id, 12)
        XCTAssertEqual(anamnesi.tipo, 2)

        let consulto = try await service.createConsulto(
            patientId: 17,
            data: "2026-01-11T09:00:00Z",
            problemaIniziale: "Problema"
        )
        XCTAssertEqual(consulto.id, 13)
        XCTAssertEqual(consulto.problemaIniziale, "Problema")
    }

    @MainActor
    func testCreatePatientDetailsOmitsOptionalFieldsAndPropagatesFailures() async throws {
        let session = makeCreationSession()
        defer { session.invalidateAndCancel() }
        let client = APIClient(baseURL: "https://minimal.example.test", session: session)
        let service = PazienteService(client: client, tokenProvider: { "test-token" })
        let anamnesi = try await service.createAnamnesiRemota(
            patientId: 17, data: nil, tipo: 2, descrizione: nil
        )
        XCTAssertNil(anamnesi.data)
        let consulto = try await service.createConsulto(
            patientId: 17, data: "2026-01-11T09:00:00Z", problemaIniziale: nil
        )
        XCTAssertNil(consulto.problemaIniziale)

        let failingService = PazienteService(
            client: APIClient(baseURL: "https://failure.example.test", session: session),
            tokenProvider: { "test-token" }
        )
        do {
            _ = try await failingService.createAnamnesiRemota(
                patientId: 17, data: nil, tipo: 2, descrizione: nil
            )
            XCTFail("An unsuccessful creation must throw")
        } catch {
            XCTAssertFalse(error is CancellationError)
        }
        do {
            _ = try await failingService.createConsulto(
                patientId: 17, data: "2026-01-11T09:00:00Z", problemaIniziale: nil
            )
            XCTFail("An unsuccessful creation must throw")
        } catch {
            XCTAssertFalse(error is CancellationError)
        }
    }

    @MainActor
    func testPatientDetailsPropagateCollectionFailure() async {
        let session = makeDetailsSession()
        defer { session.invalidateAndCancel() }
        let service = PazienteService(
            client: APIClient(baseURL: "https://failure.example.test", session: session),
            tokenProvider: { "test-token" }
        )
        do {
            _ = try await service.patientGraph(id: 17)
            XCTFail("A failed collection request must not return incomplete details")
        } catch {
            XCTAssertFalse(error is CancellationError)
        }
    }

    @MainActor
    func testPatientDetailsRejectInvalidPaginationAndMultipleNextAnamneses() async {
        let session = makeDetailsSession()
        defer { session.invalidateAndCancel() }
        for host in ["pagination.example.test", "multiple.example.test"] {
            let service = PazienteService(
                client: APIClient(baseURL: "https://\(host)", session: session),
                tokenProvider: { "test-token" }
            )
            do {
                _ = try await service.patientGraph(id: 17)
                XCTFail("Invalid details must fail for \(host)")
            } catch {
                XCTAssertEqual(
                    error.localizedDescription,
                    String(localized: "paziente.detail.loadError")
                )
            }
        }
    }

    private func makeDetailsSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [PatientDetailsURLProtocol.self]
        return URLSession(configuration: configuration)
    }

    private func makeCreationSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [PatientCreationURLProtocol.self]
        return URLSession(configuration: configuration)
    }
}

private final class PatientCreationURLProtocol: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { true }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        do {
            let url = try XCTUnwrap(request.url)
            XCTAssertEqual(request.httpMethod, "POST")
            XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer test-token")
            XCTAssertEqual(request.value(forHTTPHeaderField: "Content-Type"), "application/json")
            let data = try XCTUnwrap(request.httpBody)
            let payload = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
            let minimal = url.host != "create.example.test"
            let responseBody: [String: Any]
            switch url.path {
            case "/pazienti/17/anamnesi-remote":
                XCTAssertEqual(payload["tipo"] as? Int, 2)
                XCTAssertEqual(payload["data"] as? String, minimal ? nil : "2026-01-11T09:00:00Z")
                XCTAssertEqual(payload["descrizione"] as? String, minimal ? nil : "Descrizione")
                XCTAssertEqual(Set(payload.keys), minimal ? ["tipo"] : ["tipo", "data", "descrizione"])
                responseBody = [
                    "ID": 12, "ID_paziente": 17, "tipo": 2,
                    "data": payload["data"] ?? NSNull(),
                    "descrizione": payload["descrizione"] ?? NSNull()
                ]
            case "/pazienti/17/consulti":
                XCTAssertEqual(payload["data"] as? String, "2026-01-11T09:00:00Z")
                XCTAssertEqual(payload["problema_iniziale"] as? String, minimal ? nil : "Problema")
                XCTAssertEqual(Set(payload.keys), minimal ? ["data"] : ["data", "problema_iniziale"])
                responseBody = [
                    "ID": 13, "ID_paziente": 17, "data": "2026-01-11T09:00:00Z",
                    "problema_iniziale": payload["problema_iniziale"] ?? NSNull()
                ]
            default:
                throw URLError(.unsupportedURL)
            }
            let status = url.host == "failure.example.test" ? 500 : 201
            let response = try XCTUnwrap(
                HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)
            )
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: try JSONSerialization.data(withJSONObject: responseBody))
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            XCTFail("Invalid creation fixture request: \(error)")
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}

private final class PatientDetailsURLProtocol: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { true }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        do {
            let url = try XCTUnwrap(request.url)
            XCTAssertEqual(request.httpMethod, "GET")
            XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer test-token")
            XCTAssertFalse(url.path.contains("/graph"))
            let status = url.host == "failure.example.test" && url.path.hasSuffix("/esami")
                ? 500 : 200
            let body: [String: Any]
            if status == 200 {
                body = try Self.responseBody(url: url)
            } else {
                body = ["error": "Collection unavailable"]
            }
            let response = try XCTUnwrap(
                HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)
            )
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: try JSONSerialization.data(withJSONObject: body))
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            XCTFail("Invalid details fixture request: \(error)")
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}

    private static func responseBody(url: URL) throws -> [String: Any] {
        if url.path == "/pazienti/17" {
            return [
                "ID": 17, "nome": "Ada", "cognome": "Bianchi",
                "professione": NSNull(), "indirizzo": NSNull(), "citta": "Roma",
                "telefono": NSNull(), "cellulare": NSNull(), "prov": "RM",
                "cap": "00100", "email": NSNull(), "data_nascita": "1980-02-03"
            ]
        }
        let components = try XCTUnwrap(URLComponents(url: url, resolvingAgainstBaseURL: false))
        let pageValue = try XCTUnwrap(
            components.queryItems?.first(where: { $0.name == "page" })?.value
        )
        let page = try XCTUnwrap(Int(pageValue))
        XCTAssertEqual(components.queryItems?.first(where: { $0.name == "limit" })?.value, "25")
        let populated = url.host != "empty.example.test"
        let ids = populated ? (page == 1 ? Array(1...25) : [26]) : []
        var entries: [[String: Any]] = []
        switch url.path {
        case "/pazienti/17/anamnesi-remote":
            entries = ids.map {
                ["ID": $0, "ID_paziente": 17, "data": NSNull(),
                 "tipo": 1, "descrizione": "Anamnesi"]
            }
        case "/pazienti/17/consulti":
            entries = ids.map {
                ["ID": $0, "ID_paziente": 17, "data": "2026-01-11T09:00:00.000Z",
                 "problema_iniziale": "Dolore cervicale"]
            }
        default:
            let segments = url.path.split(separator: "/")
            guard segments.count == 5,
                  segments[0] == "pazienti", segments[1] == "17",
                  segments[2] == "consulti",
                  let consultoID = Int(segments[3]), (1...26).contains(consultoID) else {
                throw URLError(.unsupportedURL)
            }
            let childIDs = consultoID == 1 ? ids : []
            switch segments[4] {
            case "esami":
                entries = childIDs.map {
                    ["ID": $0, "ID_consulto": consultoID, "ID_paziente": 17,
                     "data": NSNull(), "descrizione": "Radiografia", "tipo": 1]
                }
            case "trattamenti":
                entries = childIDs.map {
                    ["ID": $0, "ID_consulto": consultoID, "ID_paziente": 17,
                     "data": NSNull(), "descrizione": "Trattamento"]
                }
            case "valutazioni":
                entries = childIDs.map {
                    ["ID": $0, "ID_consulto": consultoID, "ID_paziente": 17,
                     "strutturale": NSNull(), "cranio_sacrale": "Valutazione",
                     "ak_ortodontica": NSNull()]
                }
            case "anamnesi-prossime":
                if consultoID == 1 {
                    entries = [
                        ["ID_consulto": consultoID, "ID_paziente": 17,
                         "prima_volta": "Ieri", "tipologia": NSNull(),
                         "localizzazione": "Cervicale", "irradiazione": NSNull(),
                         "periodo_insorgenza": NSNull(), "durata": NSNull(),
                         "familiarita": NSNull(), "altre_terapie": NSNull(), "varie": NSNull()]
                    ]
                    if url.host == "multiple.example.test" {
                        entries.append(contentsOf: entries)
                    }
                }
            default:
                throw URLError(.unsupportedURL)
            }
        }
        return [
            "data": entries,
            "page": url.host == "pagination.example.test" ? 0 : page,
            "limit": 25
        ]
    }
}
