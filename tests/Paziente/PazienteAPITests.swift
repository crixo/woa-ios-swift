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
