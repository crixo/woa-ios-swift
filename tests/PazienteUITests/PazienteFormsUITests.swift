import XCTest

@MainActor
final class PazienteFormsUITests: XCTestCase {
    func testEditingPatientUpdatesDisplayedDetails() throws {
        let app = launchPatientDetails()
        let patientName = app.staticTexts["patient.detail.name"]
        XCTAssertTrue(patientName.waitForExistence(timeout: 10))
        XCTAssertEqual(patientName.label, "Ada")

        element("patient.detail.edit", in: app).tap()
        let nameField = app.textFields["patient.form.name"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 5))
        try replaceText(nameField, with: "Luisa")
        element("form.save", in: app).tap()

        XCTAssertTrue(patientName.waitForExistence(timeout: 5))
        XCTAssertEqual(patientName.label, "Luisa")
    }

    func testConsultationAndEvaluationSavesUpdateDisplayedDetails() throws {
        let app = launchPatientDetails()
        XCTAssertTrue(app.staticTexts["patient.detail.name"].waitForExistence(timeout: 10))

        element("patient.detail.consultations", in: app).tap()
        element("patient.detail.consultation.23", in: app).tap()
        let consultationProblem = app.staticTexts["consultation.detail.problem"]
        XCTAssertTrue(consultationProblem.waitForExistence(timeout: 5))

        element("consultation.detail.edit", in: app).tap()
        let problemField = app.textFields["consultation.form.initialProblem"]
        XCTAssertTrue(problemField.waitForExistence(timeout: 5))
        try replaceText(problemField, with: "Dolore aggiornato")
        element("form.save", in: app).tap()
        XCTAssertTrue(consultationProblem.waitForExistence(timeout: 5))
        XCTAssertEqual(consultationProblem.label, "Dolore aggiornato")

        element("consultation.detail.evaluations", in: app).tap()
        element("consultation.detail.addEvaluation", in: app).tap()
        let structuralField = app.textFields["evaluation.form.strutturale"]
        XCTAssertTrue(structuralField.waitForExistence(timeout: 5))
        try replaceText(structuralField, with: "Valutazione strutturale")
        try replaceText(
            app.textFields["evaluation.form.cranio_sacrale"],
            with: "Valutazione cranio sacrale"
        )
        try replaceText(
            app.textFields["evaluation.form.ak_ortodontica"],
            with: "Valutazione ortodontica"
        )
        element("form.save", in: app).tap()

        let savedEvaluation = element("consultation.detail.evaluation.33", in: app)
        XCTAssertTrue(savedEvaluation.waitForExistence(timeout: 5))
        savedEvaluation.tap()
        XCTAssertEqual(
            app.textFields["evaluation.form.strutturale"].value as? String,
            "Valutazione strutturale"
        )
    }

    func testFakeSignInNavigatesToPatientSearch() {
        let app = launchApp(arguments: ["--ui-testing-auth"])
        let signInButton = app.buttons["auth.signIn"]
        XCTAssertTrue(signInButton.waitForExistence(timeout: 5))

        signInButton.tap()

        XCTAssertTrue(app.textFields["patient.search.query"].waitForExistence(timeout: 5))
        XCTAssertFalse(signInButton.exists)
    }

    func testPatientSearchResultsNavigateToPatientDetails() {
        let app = launchApp(arguments: ["--ui-testing-auth", "--ui-testing-authenticated"])
        let searchField = app.textFields["patient.search.query"]
        XCTAssertTrue(searchField.waitForExistence(timeout: 5))
        searchField.tap()
        searchField.typeText("Ada")

        let patientResult = element("patient.search.result.17", in: app)
        XCTAssertTrue(patientResult.waitForExistence(timeout: 10))
        searchField.typeText("\n")
        patientResult.tap()

        let patientName = app.staticTexts["patient.detail.name"]
        XCTAssertTrue(patientName.waitForExistence(timeout: 10))
        XCTAssertEqual(patientName.label, "Ada")
    }

    private func launchPatientDetails() -> XCUIApplication {
        launchApp(arguments: ["--ui-testing"])
    }

    private func launchApp(arguments: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = arguments
        app.launch()
        return app
    }

    private func element(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(identifier: identifier)
            .firstMatch
    }

    private func replaceText(_ field: XCUIElement, with text: String) throws {
        field.tap()
        let currentValue = try XCTUnwrap(field.value as? String)
        let placeholder = field.placeholderValue ?? ""
        let textToReplace = currentValue == placeholder ? "" : currentValue
        let deleteKeys = String(
            repeating: XCUIKeyboardKey.delete.rawValue,
            count: textToReplace.count
        )
        field.typeText(deleteKeys + text)
    }
}
