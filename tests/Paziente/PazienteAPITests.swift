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

    @MainActor
    func testRequiredFieldsConfigurationDecodesAndMatchesEntityFields() throws {
        let json = """
        {
          "data": [
            {"entity": "Paziente", "field": "nome"},
            {"entity": "consulto", "field": "data"}
          ]
        }
        """

        let configuration = try JSONDecoder().decode(
            RequiredFieldsConfiguration.self,
            from: Data(json.utf8)
        )

        XCTAssertTrue(configuration.isRequired(entity: "paziente", field: "nome"))
        XCTAssertFalse(configuration.isRequired(entity: "consulto", field: "problema_iniziale", apiRequired: false))
        XCTAssertFalse(configuration.isRequired(entity: "esame", field: "descrizione"))
        XCTAssertTrue(configuration.isRequired(entity: "esame", field: "tipo", apiRequired: true))
        XCTAssertTrue(configuration.isRequired(entity: "esame", field: "data", dateField: true))
    }

    @MainActor
    func testRequiredFieldsEndpointReturnsBackendConfiguration() async throws {
        let session = makeHappyPathSession()
        defer { session.invalidateAndCancel() }
        let service = PazienteService(
            client: APIClient(baseURL: "https://happy.example.test", session: session),
            tokenProvider: { "test-token" }
        )

        let configuration = try await service.requiredFields()

        XCTAssertTrue(configuration.isRequired(entity: "consulto", field: "problema_iniziale"))
        XCTAssertTrue(configuration.isRequired(entity: "esame", field: "tipo"))
    }

    @MainActor
    func testSearchReturnsDecodedPatients() async throws {
        let session = makeHappyPathSession()
        defer { session.invalidateAndCancel() }
        let service = PazienteService(
            client: APIClient(baseURL: "https://happy.example.test", session: session),
            tokenProvider: { "test-token" }
        )

        let patients = try await service.search(filter: "Ada")

        XCTAssertEqual(patients.count, 1)
        XCTAssertEqual(patients.first?.id, 17)
        XCTAssertEqual(patients.first?.nome, "Ada")
        XCTAssertEqual(patients.first?.cognome, "Bianchi")
    }

    @MainActor
    func testPatientFormCreatesAllFieldsAndUsesDateOnlyBirthDate() async throws {
        let session = makePatientFormSession()
        defer { session.invalidateAndCancel() }
        let service = PazienteService(
            client: APIClient(baseURL: "https://full.example.test", session: session),
            tokenProvider: { "test-token" }
        )
        let form = PazienteFormViewModel(service: service, patient: nil)
        form.nome = "Ada"
        form.cognome = "Bianchi"
        form.professione = "Medico"
        form.indirizzo = "Via Roma"
        form.citta = "Roma"
        form.telefono = "123"
        form.cellulare = "456"
        form.prov = "RM"
        form.cap = "00100"
        form.email = "ada@example.test"
        let utc = try XCTUnwrap(TimeZone(secondsFromGMT: 0))
        let date = try XCTUnwrap(PatientDate.parse("1980-02-03", timeZone: utc))
        form.dataNascita = PatientDate.dateOnly(date, timeZone: utc)

        let result = await form.save()
        let saved = try XCTUnwrap(result)
        XCTAssertEqual(saved.dataNascita, "1980-02-03")
        XCTAssertEqual(form.createdPatient?.id, 17)
    }

    @MainActor
    func testPatientFormCreatesWithOnlyRequiredFields() async throws {
        let session = makePatientFormSession()
        defer { session.invalidateAndCancel() }
        let service = PazienteService(
            client: APIClient(baseURL: "https://minimal.example.test", session: session),
            tokenProvider: { "test-token" }
        )
        let form = PazienteFormViewModel(service: service, patient: nil)
        form.nome = "Ada"
        form.cognome = "Bianchi"
        form.dataNascita = "1980-02-03"
        let result = await form.save()
        let saved = try XCTUnwrap(result)
        XCTAssertEqual(saved.dataNascita, "1980-02-03")
        XCTAssertNil(saved.email)
    }

    @MainActor
    func testPatientFormUpdatesAndClearsSupportedTextFields() async throws {
        let session = makePatientFormSession()
        defer { session.invalidateAndCancel() }
        let service = PazienteService(
            client: APIClient(baseURL: "https://update.example.test", session: session),
            tokenProvider: { "test-token" }
        )
        let patient = try patientFormFixture()
        let detail = PazienteDetailViewModel(
            service: service,
            patientID: patient.id,
            graph: PazienteGraph(paziente: patient, anamnesiRemote: [], consulti: [])
        )
        let form = PazienteFormViewModel(service: service, patient: patient)
        form.nome = "Luisa"
        form.citta = ""
        let result = await form.save()
        let saved = try XCTUnwrap(result)
        detail.updatePaziente(saved)
        XCTAssertEqual(saved.nome, "Luisa")
        XCTAssertEqual(saved.citta, "")
        XCTAssertEqual(saved.email, "ada@example.test")
        XCTAssertEqual(detail.graph?.paziente.nome, "Luisa")
        XCTAssertEqual(detail.graph?.paziente.citta, "")
    }

    @MainActor
    func testPatientFormUpdatesExistingProvinceEmailAndBirthDate() async throws {
        let session = makePatientFormSession()
        defer { session.invalidateAndCancel() }
        let service = PazienteService(
            client: APIClient(baseURL: "https://update-fields.example.test", session: session),
            tokenProvider: { "test-token" }
        )
        let form = PazienteFormViewModel(service: service, patient: try patientFormFixture())
        form.prov = "MI"
        form.email = "luisa@example.test"
        form.dataNascita = "1990-04-05"
        let result = await form.save()
        let saved = try XCTUnwrap(result)
        XCTAssertEqual(saved.prov, "MI")
        XCTAssertEqual(saved.email, "luisa@example.test")
        XCTAssertEqual(saved.dataNascita, "1990-04-05")
    }

    @MainActor
    func testPatientFormCreateAndEditUpdatesPatientDetails() async throws {
        let session = makeHappyPathSession()
        defer { session.invalidateAndCancel() }
        let service = PazienteService(
            client: APIClient(baseURL: "https://happy.example.test", session: session),
            tokenProvider: { "test-token" }
        )
        let detail = PazienteDetailViewModel(
            service: service,
            patientID: 17,
            graph: try patientGraphFixture()
        )

        let createForm = PazienteFormViewModel(service: service, patient: nil)
        await createForm.load()
        XCTAssertEqual(createForm.provinces.map(\.sigla), ["RM", "MI"])
        XCTAssertFalse(createForm.canSave)
        createForm.nome = "Ada"
        createForm.cognome = "Bianchi"
        createForm.dataNascita = "1980-02-03"
        XCTAssertTrue(createForm.canSave)
        let createResult = await createForm.save()
        let created = try XCTUnwrap(createResult)
        detail.updatePaziente(created)
        XCTAssertEqual(detail.graph?.paziente.nome, "Ada")

        let editForm = PazienteFormViewModel(service: service, patient: created)
        await editForm.load()
        editForm.nome = "Luisa"
        let updateResult = await editForm.save()
        let updated = try XCTUnwrap(updateResult)
        detail.updatePaziente(updated)
        XCTAssertEqual(updated.cognome, "Bianchi")
        XCTAssertEqual(detail.graph?.paziente.nome, "Luisa")
    }

    @MainActor
    func testPatientFormPreventsUnsupportedClears() throws {
        let service = PazienteService(
            client: APIClient(baseURL: "https://example.test"),
            tokenProvider: { "test-token" }
        )
        let form = PazienteFormViewModel(service: service, patient: try patientFormFixture())
        XCTAssertTrue(form.canSave)
        form.prov = ""
        XCTAssertFalse(form.canSave)
        form.prov = "RM"
        form.email = "  "
        XCTAssertFalse(form.canSave)
        form.email = "ada@example.test"
        form.dataNascita = nil
        XCTAssertFalse(form.canSave)
        form.dataNascita = "1980-02-03"
        XCTAssertTrue(form.canSave)
    }

    @MainActor
    func testPatientFormReportsSaveFailure() async {
        let session = makePatientFormSession()
        defer { session.invalidateAndCancel() }
        let service = PazienteService(
            client: APIClient(baseURL: "https://failure.example.test", session: session),
            tokenProvider: { "test-token" }
        )
        let form = PazienteFormViewModel(service: service, patient: nil)
        form.nome = "Ada"
        form.cognome = "Bianchi"
        form.dataNascita = "1980-02-03"
        let result = await form.save()
        XCTAssertNil(result)
        XCTAssertNil(form.createdPatient)
        XCTAssertNotNil(form.errorMessage)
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
    func testConsultoCreateAndUpdateReturnSavedConsultation() async throws {
        let session = makeHappyPathSession()
        defer { session.invalidateAndCancel() }
        let service = PazienteService(
            client: APIClient(baseURL: "https://happy.example.test", session: session),
            tokenProvider: { "test-token" }
        )

        let createForm = ConsultoCreateViewModel(
            service: service,
            patientID: 17,
            data: try XCTUnwrap(
                ISO8601DateFormatter().date(from: "2026-01-11T09:00:00Z")
            )
        )
        await createForm.loadRequiredFields()
        XCTAssertFalse(createForm.canSave)
        createForm.problemaIniziale = "Problema iniziale"
        XCTAssertTrue(createForm.canSave)
        let createResult = await createForm.save()
        let created = try XCTUnwrap(createResult)
        XCTAssertEqual(created.id, 23)
        XCTAssertEqual(created.patientId, 17)
        XCTAssertEqual(created.problemaIniziale, "Problema iniziale")

        let patientDetail = PazienteDetailViewModel(
            service: service,
            patientID: 17,
            graph: try patientGraphFixture()
        )
        patientDetail.addConsulto(created)
        XCTAssertEqual(patientDetail.graph?.consulti.last?.consulto, created)

        let editForm = ConsultoFormViewModel(service: service, consulto: created)
        await editForm.loadRequiredFields()
        editForm.data = "2026-02-11T09:00:00Z"
        editForm.problemaIniziale = "Problema aggiornato"
        let updateResult = await editForm.save()
        let updated = try XCTUnwrap(updateResult)
        XCTAssertEqual(updated.id, 23)
        XCTAssertEqual(updated.data, "2026-02-11T09:00:00Z")
        XCTAssertEqual(updated.problemaIniziale, "Problema aggiornato")

        let consultationDetail = ConsultoDetailViewModel(graph: makeConsultoGraph(created))
        consultationDetail.updateConsulto(updated)
        XCTAssertEqual(consultationDetail.graph.consulto.problemaIniziale, "Problema aggiornato")
    }

    @MainActor
    func testEsameCreateAndUpdateReturnSavedExam() async throws {
        let session = makeHappyPathSession()
        defer { session.invalidateAndCancel() }
        let service = PazienteService(
            client: APIClient(baseURL: "https://happy.example.test", session: session),
            tokenProvider: { "test-token" }
        )

        let graph = makeConsultoGraph()
        let createForm = EsameFormViewModel(service: service, graph: graph, esame: nil)
        await createForm.load()
        XCTAssertEqual(createForm.lookupOptions.map(\.id), [2, 3])
        createForm.data = "2026-01-11"
        createForm.descrizione = "Radiografia"
        createForm.tipo = "2"
        XCTAssertTrue(createForm.canSave)
        let createResult = await createForm.save()
        let created = try XCTUnwrap(createResult)
        XCTAssertEqual(created.id, 31)
        XCTAssertEqual(created.patientId, 17)
        XCTAssertEqual(created.consultoId, 23)
        XCTAssertEqual(created.tipo, 2)
        XCTAssertEqual(created.descrizione, "Radiografia")

        let detail = ConsultoDetailViewModel(graph: graph)
        detail.saveEsame(created)
        let editForm = EsameFormViewModel(service: service, graph: graph, esame: created)
        await editForm.load()
        editForm.data = "2026-02-11"
        editForm.descrizione = "Ecografia"
        editForm.tipo = "3"
        let updateResult = await editForm.save()
        let updated = try XCTUnwrap(updateResult)
        detail.saveEsame(updated)
        XCTAssertEqual(updated.id, 31)
        XCTAssertEqual(updated.data, "2026-02-11")
        XCTAssertEqual(updated.descrizione, "Ecografia")
        XCTAssertEqual(updated.tipo, 3)
        XCTAssertEqual(detail.graph.esami.count, 1)
        XCTAssertEqual(detail.graph.esami.first?.descrizione, "Ecografia")
    }

    @MainActor
    func testTrattamentoCreateAndUpdateReturnSavedTreatment() async throws {
        let session = makeHappyPathSession()
        defer { session.invalidateAndCancel() }
        let service = PazienteService(
            client: APIClient(baseURL: "https://happy.example.test", session: session),
            tokenProvider: { "test-token" }
        )

        let graph = makeConsultoGraph()
        let createForm = TrattamentoFormViewModel(
            service: service,
            graph: graph,
            trattamento: nil
        )
        await createForm.loadRequiredFields()
        createForm.data = "2026-01-11"
        createForm.descrizione = "Trattamento"
        XCTAssertTrue(createForm.canSave)
        let createResult = await createForm.save()
        let created = try XCTUnwrap(createResult)
        XCTAssertEqual(created.id, 32)
        XCTAssertEqual(created.patientId, 17)
        XCTAssertEqual(created.consultoId, 23)
        XCTAssertEqual(created.descrizione, "Trattamento")

        let detail = ConsultoDetailViewModel(graph: graph)
        detail.saveTrattamento(created)
        let editForm = TrattamentoFormViewModel(
            service: service,
            graph: graph,
            trattamento: created
        )
        await editForm.loadRequiredFields()
        editForm.data = "2026-02-11"
        editForm.descrizione = "Trattamento aggiornato"
        let updateResult = await editForm.save()
        let updated = try XCTUnwrap(updateResult)
        detail.saveTrattamento(updated)
        XCTAssertEqual(updated.id, 32)
        XCTAssertEqual(updated.data, "2026-02-11")
        XCTAssertEqual(updated.descrizione, "Trattamento aggiornato")
        XCTAssertEqual(detail.graph.trattamenti.count, 1)
        XCTAssertEqual(detail.graph.trattamenti.first?.descrizione, "Trattamento aggiornato")
    }

    @MainActor
    func testValutazioneCreateAndUpdateReturnSavedEvaluation() async throws {
        let session = makeHappyPathSession()
        defer { session.invalidateAndCancel() }
        let service = PazienteService(
            client: APIClient(baseURL: "https://happy.example.test", session: session),
            tokenProvider: { "test-token" }
        )

        let graph = makeConsultoGraph()
        let createForm = ValutazioneFormViewModel(
            service: service,
            graph: graph,
            valutazione: nil
        )
        await createForm.loadRequiredFields()
        XCTAssertFalse(createForm.canSave)
        createForm.strutturale = "Strutturale"
        createForm.cranioSacrale = "Cranio sacrale"
        createForm.akOrtodontica = "Ortodontica"
        XCTAssertTrue(createForm.canSave)
        let createResult = await createForm.save()
        let created = try XCTUnwrap(createResult)
        XCTAssertEqual(created.id, 33)
        XCTAssertEqual(created.patientId, 17)
        XCTAssertEqual(created.consultoId, 23)
        XCTAssertEqual(created.cranioSacrale, "Cranio sacrale")

        let detail = ConsultoDetailViewModel(graph: graph)
        detail.saveValutazione(created)
        let editForm = ValutazioneFormViewModel(
            service: service,
            graph: graph,
            valutazione: created
        )
        await editForm.loadRequiredFields()
        editForm.strutturale = "Nuova strutturale"
        editForm.cranioSacrale = "Nuova cranio sacrale"
        editForm.akOrtodontica = "Nuova ortodontica"
        let updateResult = await editForm.save()
        let updated = try XCTUnwrap(updateResult)
        detail.saveValutazione(updated)
        XCTAssertEqual(updated.id, 33)
        XCTAssertEqual(updated.strutturale, "Nuova strutturale")
        XCTAssertEqual(updated.cranioSacrale, "Nuova cranio sacrale")
        XCTAssertEqual(updated.akOrtodontica, "Nuova ortodontica")
        XCTAssertEqual(detail.graph.valutazioni.count, 1)
        XCTAssertEqual(detail.graph.valutazioni.first?.akOrtodontica, "Nuova ortodontica")
    }

    @MainActor
    func testAnamnesiProssimaCreateAndUpdateReturnSavedValues() async throws {
        let session = makeHappyPathSession()
        defer { session.invalidateAndCancel() }
        let service = PazienteService(
            client: APIClient(baseURL: "https://happy.example.test", session: session),
            tokenProvider: { "test-token" }
        )
        let graph = makeConsultoGraph()
        let createForm = AnamnesiProssimaFormViewModel(
            service: service,
            graph: graph,
            anamnesi: nil
        )
        await createForm.loadRequiredFields()
        XCTAssertFalse(createForm.canSave)
        createForm.primaVolta = "Ieri"
        createForm.tipologia = "Dolore"
        createForm.localizzazione = "Cervicale"
        createForm.irradiazione = "Spalla"
        createForm.periodoInsorgenza = "Mattina"
        createForm.durata = "Un'ora"
        createForm.familiarita = "No"
        createForm.altreTerapie = "Nessuna"
        createForm.varie = "Note"
        XCTAssertTrue(createForm.canSave)
        let createResult = await createForm.save()
        let created = try XCTUnwrap(createResult)
        XCTAssertEqual(created.patientId, 17)
        XCTAssertEqual(created.consultoId, 23)
        XCTAssertEqual(created.localizzazione, "Cervicale")

        let detail = ConsultoDetailViewModel(graph: graph)
        detail.saveAnamnesiProssima(created)
        let editForm = AnamnesiProssimaFormViewModel(
            service: service,
            graph: graph,
            anamnesi: created
        )
        await editForm.loadRequiredFields()
        editForm.varie = "Note aggiornate"
        let updateResult = await editForm.save()
        let updated = try XCTUnwrap(updateResult)
        detail.saveAnamnesiProssima(updated)
        XCTAssertEqual(updated.patientId, 17)
        XCTAssertEqual(updated.consultoId, 23)
        XCTAssertEqual(updated.localizzazione, "Cervicale")
        XCTAssertEqual(updated.varie, "Note aggiornate")
        XCTAssertEqual(detail.graph.anamnesiProssima?.varie, "Note aggiornate")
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
    func testRemoteAnamnesisFormCreateAndEditUpdatesPatientDetails() async throws {
        let session = makeHappyPathSession()
        defer { session.invalidateAndCancel() }
        let service = PazienteService(
            client: APIClient(baseURL: "https://happy.example.test", session: session),
            tokenProvider: { "test-token" }
        )
        let detail = PazienteDetailViewModel(
            service: service,
            patientID: 17,
            graph: try patientGraphFixture()
        )

        let createForm = AnamnesiRemotaFormViewModel(service: service, patientID: 17)
        await createForm.load()
        XCTAssertEqual(createForm.lookupOptions.map(\.id), [2, 3])
        createForm.tipo = "2"
        createForm.data = "2026-01-11"
        createForm.descrizione = "Descrizione"
        XCTAssertTrue(createForm.canSave)
        let createResult = await createForm.save()
        let created = try XCTUnwrap(createResult)
        detail.addAnamnesiRemota(created)
        XCTAssertEqual(detail.graph?.anamnesiRemote.count, 1)
        XCTAssertEqual(detail.graph?.anamnesiRemote.first?.descrizione, "Descrizione")

        let editForm = AnamnesiRemotaFormViewModel(
            service: service,
            patientID: 17,
            anamnesi: created
        )
        await editForm.load()
        editForm.tipo = "3"
        editForm.data = "2026-02-11"
        editForm.descrizione = "Descrizione aggiornata"
        let updateResult = await editForm.save()
        let updated = try XCTUnwrap(updateResult)
        detail.updateAnamnesiRemota(updated)
        XCTAssertEqual(detail.graph?.anamnesiRemote.count, 1)
        XCTAssertEqual(detail.graph?.anamnesiRemote.first?.tipo, 3)
        XCTAssertEqual(detail.graph?.anamnesiRemote.first?.data, "2026-02-11")
        XCTAssertEqual(
            detail.graph?.anamnesiRemote.first?.descrizione,
            "Descrizione aggiornata"
        )
    }

    @MainActor
    func testUpdateRemoteAnamnesisUsesDocumentedRequestAndDecodesResponse() async throws {
        let session = makeCreationSession()
        defer { session.invalidateAndCancel() }
        let service = PazienteService(
            client: APIClient(baseURL: "https://update-anamnesi.example.test", session: session),
            tokenProvider: { "test-token" }
        )

        let updated = try await service.updateAnamnesiRemota(
            patientId: 17,
            anamnesiId: 12,
            data: "2026-02-11T09:00:00Z",
            tipo: 3,
            descrizione: ""
        )

        XCTAssertEqual(updated.id, 12)
        XCTAssertEqual(updated.patientId, 17)
        XCTAssertEqual(updated.tipo, 3)
        XCTAssertEqual(updated.data, "2026-02-11T09:00:00Z")
        XCTAssertEqual(updated.descrizione, "")
    }

    @MainActor
    func testUpdateRemoteAnamnesisOmitsUnchangedOptionalFields() async throws {
        let session = makeCreationSession()
        defer { session.invalidateAndCancel() }
        let service = PazienteService(
            client: APIClient(baseURL: "https://update-minimal-anamnesi.example.test", session: session),
            tokenProvider: { "test-token" }
        )

        let updated = try await service.updateAnamnesiRemota(
            patientId: 17, anamnesiId: 12, data: nil, tipo: 3, descrizione: nil
        )

        XCTAssertEqual(updated.data, "2026-01-11T09:00:00Z")
        XCTAssertEqual(updated.descrizione, "Descrizione")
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

    @MainActor
    func testLookupModelsDecodeOpenAPIFields() throws {
        let province = try JSONDecoder().decode(
            LookupProvince.self,
            from: Data(#"{"sigla":"RM","descrizione":"Roma"}"#.utf8)
        )
        let withId = try JSONDecoder().decode(
            LookupWithId.self,
            from: Data(#"{"ID":2,"descrizione":"Anamnesi remota"}"#.utf8)
        )

        XCTAssertEqual(province.sigla, "RM")
        XCTAssertEqual(province.descrizione, "Roma")
        XCTAssertEqual(withId.id, 2)
        XCTAssertEqual(withId.descrizione, "Anamnesi remota")
    }

    @MainActor
    func testLookupEndpointsReturnBackendValues() async throws {
        let session = makeLookupSession()
        defer { session.invalidateAndCancel() }
        let service = PazienteService(
            client: APIClient(baseURL: "https://lookup.example.test", session: session),
            tokenProvider: { "test-token" }
        )

        let provinces = try await service.lookupProvinces()
        let anamnesi = try await service.lookupAnamnesi()
        let esami = try await service.lookupEsami()

        XCTAssertEqual(provinces.map(\.sigla), ["RM", "MI"])
        XCTAssertEqual(anamnesi.map(\.id), [1, 2])
        XCTAssertEqual(esami.map(\.descrizione), ["Radiografia", "Ecografia"])
    }

    private func makeHappyPathSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [HappyPathURLProtocol.self]
        return URLSession(configuration: configuration)
    }

    private func makeLookupSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [LookupURLProtocol.self]
        return URLSession(configuration: configuration)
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

    private func makePatientFormSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [PatientFormURLProtocol.self]
        return URLSession(configuration: configuration)
    }

    private func patientFormFixture() throws -> Paziente {
        let json = """
        {"ID":17,"nome":"Ada","cognome":"Bianchi","professione":"Medico",
         "indirizzo":"Via Roma","citta":"Roma","telefono":"123","cellulare":"456",
         "prov":"RM","cap":"00100","email":"ada@example.test","data_nascita":"1980-02-03"}
        """
        return try JSONDecoder().decode(Paziente.self, from: Data(json.utf8))
    }

    private func patientGraphFixture() throws -> PazienteGraph {
        PazienteGraph(
            paziente: try patientFormFixture(),
            anamnesiRemote: [],
            consulti: []
        )
    }

    private func makeConsultoGraph(_ consulto: Consulto? = nil) -> ConsultoGraph {
        ConsultoGraph(
            consulto: consulto ?? Consulto(
                id: 23,
                patientId: 17,
                data: "2026-01-11T09:00:00Z",
                problemaIniziale: "Problema iniziale"
            ),
            esami: [],
            trattamenti: [],
            valutazioni: [],
            anamnesiProssima: nil
        )
    }
}

private final class PatientFormURLProtocol: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        do {
            let url = try XCTUnwrap(request.url)
            let updating = url.host == "update.example.test" || url.host == "update-fields.example.test"
            XCTAssertEqual(request.httpMethod, updating ? "PUT" : "POST")
            XCTAssertEqual(url.path, updating ? "/pazienti/17" : "/pazienti")
            XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer test-token")
            XCTAssertEqual(request.value(forHTTPHeaderField: "Content-Type"), "application/json")
            let data = try XCTUnwrap(request.httpBody)
            let payload = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: String])
            if url.host == "full.example.test" {
                XCTAssertEqual(payload, [
                    "nome": "Ada", "cognome": "Bianchi",
                    "professione": "Medico", "indirizzo": "Via Roma",
                    "citta": "Roma", "telefono": "123", "cellulare": "456",
                    "prov": "RM", "cap": "00100", "email": "ada@example.test",
                    "data_nascita": "1980-02-03"
                ])
            } else if url.host == "update-fields.example.test" {
                XCTAssertEqual(payload, [
                    "nome": "Ada", "cognome": "Bianchi", "prov": "MI",
                    "email": "luisa@example.test", "data_nascita": "1990-04-05"
                ])
            } else if updating {
                XCTAssertEqual(payload, ["nome": "Luisa", "cognome": "Bianchi", "citta": ""])
            } else {
                XCTAssertEqual(payload, ["nome": "Ada", "cognome": "Bianchi"])
            }
            var responseBody: [String: Any] = ["ID": 17]
            if updating {
                let existing: [String: String] = [
                    "professione": "Medico", "indirizzo": "Via Roma", "citta": "Roma",
                    "telefono": "123", "cellulare": "456", "prov": "RM", "cap": "00100",
                    "email": "ada@example.test", "data_nascita": "1980-02-03"
                ]
                for (key, value) in existing {
                    responseBody[key] = value
                }
            }
            for key in ["nome", "cognome", "professione", "indirizzo", "citta", "telefono",
                        "cellulare", "prov", "cap", "email", "data_nascita"] {
                if let value = payload[key] {
                    responseBody[key] = value
                } else if responseBody[key] == nil {
                    responseBody[key] = NSNull()
                }
            }
            let status = url.host == "failure.example.test" ? 500 : (updating ? 200 : 201)
            let response = try XCTUnwrap(
                HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)
            )
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: try JSONSerialization.data(withJSONObject: responseBody))
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            XCTFail("Invalid patient form fixture request: \(error)")
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}

private final class PatientCreationURLProtocol: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { true }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        do {
            let url = try XCTUnwrap(request.url)
            let updating = url.path == "/pazienti/17/anamnesi-remote/12"
            XCTAssertEqual(request.httpMethod, updating ? "PUT" : "POST")
            XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer test-token")
            XCTAssertEqual(request.value(forHTTPHeaderField: "Content-Type"), "application/json")
            let data = try XCTUnwrap(request.httpBody)
            let payload = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
            let minimal = url.host != "create.example.test"
            let responseBody: [String: Any]
            switch url.path {
            case "/pazienti/17/anamnesi-remote/12":
                XCTAssertEqual(payload["tipo"] as? Int, 3)
                if url.host == "update-minimal-anamnesi.example.test" {
                    XCTAssertEqual(Set(payload.keys), ["tipo"])
                } else {
                    XCTAssertEqual(Set(payload.keys), ["tipo", "data", "descrizione"])
                    XCTAssertEqual(payload["data"] as? String, "2026-02-11T09:00:00Z")
                    XCTAssertEqual(payload["descrizione"] as? String, "")
                }
                responseBody = [
                    "ID": 12, "ID_paziente": 17, "tipo": 3,
                    "data": payload["data"] ?? "2026-01-11T09:00:00Z",
                    "descrizione": payload["descrizione"] ?? "Descrizione"
                ]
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
            let status = url.host == "failure.example.test" ? 500 : (updating ? 200 : 201)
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

private final class LookupURLProtocol: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        do {
            let url = try XCTUnwrap(request.url)
            XCTAssertEqual(request.httpMethod, "GET")
            XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer test-token")

            let data: [[String: Any]]
            switch url.path {
            case "/lookup/province":
                data = [
                    ["sigla": "RM", "descrizione": "Roma"],
                    ["sigla": "MI", "descrizione": "Milano"]
                ]
            case "/lookup/anamnesi":
                data = [
                    ["ID": 1, "descrizione": "Anamnesi 1"],
                    ["ID": 2, "descrizione": "Anamnesi 2"]
                ]
            case "/lookup/esami":
                data = [
                    ["ID": 1, "descrizione": "Radiografia"],
                    ["ID": 2, "descrizione": "Ecografia"]
                ]
            default:
                throw URLError(.unsupportedURL)
            }

            let response = try XCTUnwrap(
                HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)
            )
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(
                self,
                didLoad: try JSONSerialization.data(withJSONObject: ["data": data])
            )
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            XCTFail("Invalid lookup fixture request: \(error)")
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}

private final class HappyPathURLProtocol: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        do {
            let url = try XCTUnwrap(request.url)
            XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer test-token")
            let payload: [String: Any]?
            if let body = request.httpBody {
                payload = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
                XCTAssertEqual(request.value(forHTTPHeaderField: "Content-Type"), "application/json")
            } else {
                payload = nil
            }

            let responseBody: [String: Any]
            switch url.path {
            case "/required-fields":
                XCTAssertEqual(request.httpMethod, "GET")
                responseBody = [
                    "data": [
                        ["entity": "paziente", "field": "nome"],
                        ["entity": "paziente", "field": "cognome"],
                        ["entity": "paziente", "field": "data_nascita"],
                        ["entity": "consulto", "field": "problema_iniziale"],
                        ["entity": "esame", "field": "tipo"],
                        ["entity": "trattamento", "field": "descrizione"],
                        ["entity": "valutazione", "field": "strutturale"],
                        ["entity": "valutazione", "field": "cranio_sacrale"],
                        ["entity": "valutazione", "field": "ak_ortodontica"],
                        ["entity": "anamnesi_prossima", "field": "prima_volta"],
                        ["entity": "anamnesi_prossima", "field": "localizzazione"],
                        ["entity": "anamnesi_remota", "field": "descrizione"]
                    ]
                ]
            case "/lookup/province":
                XCTAssertEqual(request.httpMethod, "GET")
                responseBody = [
                    "data": [
                        ["sigla": "RM", "descrizione": "Roma"],
                        ["sigla": "MI", "descrizione": "Milano"]
                    ]
                ]
            case "/lookup/anamnesi":
                XCTAssertEqual(request.httpMethod, "GET")
                responseBody = [
                    "data": [
                        ["ID": 2, "descrizione": "Anamnesi remota"],
                        ["ID": 3, "descrizione": "Anamnesi aggiuntiva"]
                    ]
                ]
            case "/lookup/esami":
                XCTAssertEqual(request.httpMethod, "GET")
                responseBody = [
                    "data": [
                        ["ID": 2, "descrizione": "Radiografia"],
                        ["ID": 3, "descrizione": "Ecografia"]
                    ]
                ]
            case "/pazienti":
                if request.httpMethod == "GET" {
                    let components = try XCTUnwrap(
                        URLComponents(url: url, resolvingAgainstBaseURL: false)
                    )
                    XCTAssertEqual(components.queryItems?.first(where: { $0.name == "filter" })?.value, "Ada")
                    XCTAssertEqual(components.queryItems?.first(where: { $0.name == "page" })?.value, "1")
                    XCTAssertEqual(components.queryItems?.first(where: { $0.name == "limit" })?.value, "25")
                    responseBody = [
                        "data": [[
                            "ID": 17, "nome": "Ada", "cognome": "Bianchi",
                            "professione": NSNull(), "indirizzo": NSNull(), "citta": "Roma",
                            "telefono": NSNull(), "cellulare": NSNull(), "prov": NSNull(),
                            "cap": NSNull(), "email": NSNull(), "data_nascita": NSNull()
                        ]],
                        "page": 1,
                        "limit": 25
                    ]
                } else {
                    XCTAssertEqual(request.httpMethod, "POST")
                    XCTAssertEqual(
                        Set(try XCTUnwrap(payload).keys),
                        ["cognome", "nome", "data_nascita"]
                    )
                    XCTAssertEqual(payload?["nome"] as? String, "Ada")
                    XCTAssertEqual(payload?["cognome"] as? String, "Bianchi")
                    XCTAssertEqual(payload?["data_nascita"] as? String, "1980-02-03")
                    responseBody = [
                        "ID": 17,
                        "nome": payload?["nome"] ?? "",
                        "cognome": payload?["cognome"] ?? "",
                        "data_nascita": payload?["data_nascita"] ?? ""
                    ]
                }
            case "/pazienti/17":
                XCTAssertEqual(request.httpMethod, "PUT")
                XCTAssertEqual(Set(try XCTUnwrap(payload).keys), ["nome"])
                XCTAssertEqual(payload?["nome"] as? String, "Luisa")
                responseBody = [
                    "ID": 17,
                    "nome": payload?["nome"] ?? "",
                    "cognome": "Bianchi",
                    "data_nascita": "1980-02-03"
                ]
            case "/pazienti/17/consulti":
                XCTAssertEqual(request.httpMethod, "POST")
                XCTAssertEqual(Set(try XCTUnwrap(payload).keys), ["data", "problema_iniziale"])
                XCTAssertEqual(payload?["data"] as? String, "2026-01-11T09:00:00Z")
                XCTAssertEqual(payload?["problema_iniziale"] as? String, "Problema iniziale")
                responseBody = [
                    "ID": 23, "ID_paziente": 17,
                    "data": payload?["data"] ?? "",
                    "problema_iniziale": payload?["problema_iniziale"] ?? NSNull()
                ]
            case "/pazienti/17/consulti/23":
                XCTAssertEqual(request.httpMethod, "PUT")
                XCTAssertEqual(Set(try XCTUnwrap(payload).keys), ["data", "problema_iniziale"])
                XCTAssertEqual(payload?["data"] as? String, "2026-02-11T09:00:00Z")
                XCTAssertEqual(payload?["problema_iniziale"] as? String, "Problema aggiornato")
                responseBody = [
                    "ID": 23, "ID_paziente": 17,
                    "data": payload?["data"] ?? "",
                    "problema_iniziale": payload?["problema_iniziale"] ?? NSNull()
                ]
            case "/pazienti/17/anamnesi-remote",
                 "/pazienti/17/anamnesi-remote/12":
                let updating = url.path.hasSuffix("/12")
                XCTAssertEqual(request.httpMethod, updating ? "PUT" : "POST")
                XCTAssertEqual(
                    Set(try XCTUnwrap(payload).keys),
                    ["data", "tipo", "descrizione"]
                )
                XCTAssertEqual(payload?["tipo"] as? Int, updating ? 3 : 2)
                XCTAssertEqual(
                    payload?["data"] as? String,
                    updating ? "2026-02-11" : "2026-01-11"
                )
                XCTAssertEqual(
                    payload?["descrizione"] as? String,
                    updating ? "Descrizione aggiornata" : "Descrizione"
                )
                responseBody = [
                    "ID": 12,
                    "ID_paziente": 17,
                    "tipo": payload?["tipo"] ?? 0,
                    "data": payload?["data"] ?? NSNull(),
                    "descrizione": payload?["descrizione"] ?? NSNull()
                ]
            case "/pazienti/17/consulti/23/esami",
                 "/pazienti/17/consulti/23/esami/31":
                let updating = url.path.hasSuffix("/31")
                XCTAssertEqual(request.httpMethod, updating ? "PUT" : "POST")
                XCTAssertEqual(
                    Set(try XCTUnwrap(payload).keys),
                    ["data", "descrizione", "tipo"]
                )
                XCTAssertEqual(payload?["tipo"] as? Int, updating ? 3 : 2)
                XCTAssertEqual(payload?["descrizione"] as? String, updating ? "Ecografia" : "Radiografia")
                XCTAssertEqual(payload?["data"] as? String, updating ? "2026-02-11" : "2026-01-11")
                responseBody = [
                    "ID": 31, "ID_consulto": 23, "ID_paziente": 17,
                    "data": payload?["data"] ?? NSNull(),
                    "descrizione": payload?["descrizione"] ?? NSNull(),
                    "tipo": payload?["tipo"] ?? 0
                ]
            case "/pazienti/17/consulti/23/trattamenti",
                 "/pazienti/17/consulti/23/trattamenti/32":
                let updating = url.path.hasSuffix("/32")
                XCTAssertEqual(request.httpMethod, updating ? "PUT" : "POST")
                XCTAssertEqual(Set(try XCTUnwrap(payload).keys), ["data", "descrizione"])
                XCTAssertEqual(payload?["data"] as? String, updating ? "2026-02-11" : "2026-01-11")
                XCTAssertEqual(
                    payload?["descrizione"] as? String,
                    updating ? "Trattamento aggiornato" : "Trattamento"
                )
                responseBody = [
                    "ID": 32, "ID_consulto": 23, "ID_paziente": 17,
                    "data": payload?["data"] ?? NSNull(),
                    "descrizione": payload?["descrizione"] ?? NSNull()
                ]
            case "/pazienti/17/consulti/23/valutazioni",
                 "/pazienti/17/consulti/23/valutazioni/33":
                let updating = url.path.hasSuffix("/33")
                XCTAssertEqual(request.httpMethod, updating ? "PUT" : "POST")
                XCTAssertEqual(
                    Set(try XCTUnwrap(payload).keys),
                    ["strutturale", "cranio_sacrale", "ak_ortodontica"]
                )
                XCTAssertEqual(
                    payload?["strutturale"] as? String,
                    updating ? "Nuova strutturale" : "Strutturale"
                )
                XCTAssertEqual(
                    payload?["cranio_sacrale"] as? String,
                    updating ? "Nuova cranio sacrale" : "Cranio sacrale"
                )
                XCTAssertEqual(
                    payload?["ak_ortodontica"] as? String,
                    updating ? "Nuova ortodontica" : "Ortodontica"
                )
                responseBody = [
                    "ID": 33, "ID_consulto": 23, "ID_paziente": 17,
                    "strutturale": payload?["strutturale"] ?? NSNull(),
                    "cranio_sacrale": payload?["cranio_sacrale"] ?? NSNull(),
                    "ak_ortodontica": payload?["ak_ortodontica"] ?? NSNull()
                ]
            case "/pazienti/17/consulti/23/anamnesi-prossime":
                let updating = request.httpMethod == "PUT"
                XCTAssertEqual(request.httpMethod, updating ? "PUT" : "POST")
                XCTAssertEqual(
                    Set(try XCTUnwrap(payload).keys),
                    [
                        "prima_volta", "tipologia", "localizzazione", "irradiazione",
                        "periodo_insorgenza", "durata", "familiarita", "altre_terapie", "varie"
                    ]
                )
                XCTAssertEqual(payload?["prima_volta"] as? String, "Ieri")
                XCTAssertEqual(payload?["tipologia"] as? String, "Dolore")
                XCTAssertEqual(payload?["localizzazione"] as? String, "Cervicale")
                XCTAssertEqual(payload?["irradiazione"] as? String, "Spalla")
                XCTAssertEqual(payload?["periodo_insorgenza"] as? String, "Mattina")
                XCTAssertEqual(payload?["durata"] as? String, "Un'ora")
                XCTAssertEqual(payload?["familiarita"] as? String, "No")
                XCTAssertEqual(payload?["altre_terapie"] as? String, "Nessuna")
                XCTAssertEqual(
                    payload?["varie"] as? String,
                    updating ? "Note aggiornate" : "Note"
                )
                responseBody = [
                    "ID_paziente": 17, "ID_consulto": 23,
                    "prima_volta": payload?["prima_volta"] ?? NSNull(),
                    "tipologia": payload?["tipologia"] ?? NSNull(),
                    "localizzazione": payload?["localizzazione"] ?? NSNull(),
                    "irradiazione": payload?["irradiazione"] ?? NSNull(),
                    "periodo_insorgenza": payload?["periodo_insorgenza"] ?? NSNull(),
                    "durata": payload?["durata"] ?? NSNull(),
                    "familiarita": payload?["familiarita"] ?? NSNull(),
                    "altre_terapie": payload?["altre_terapie"] ?? NSNull(),
                    "varie": payload?["varie"] ?? NSNull()
                ]
            default:
                throw URLError(.unsupportedURL)
            }

            let status = request.httpMethod == "POST" ? 201 : 200
            let response = try XCTUnwrap(
                HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)
            )
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(
                self,
                didLoad: try JSONSerialization.data(withJSONObject: responseBody)
            )
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            XCTFail("Invalid happy-path fixture request: \(error)")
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
