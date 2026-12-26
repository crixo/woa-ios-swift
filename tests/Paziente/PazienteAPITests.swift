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
}
