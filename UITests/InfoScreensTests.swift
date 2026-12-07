import XCTest

final class InfoScreensTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testHomeShowsFavoritesAndOpensReports() {
        let app = launchApp(fixtures: ["favorites", "reports"])
        XCTAssertTrue(app.element("home.favorites.row.larkspur-house").waitForExistence(timeout: 10))
        XCTAssertTrue(app.element("home.favorites.row.quince-court").exists)

        let report = app.element("home.yourReports.row.11111111-1111-1111-1111-111111111111")
        XCTAssertTrue(report.exists)
        XCTAssertTrue(app.element("home.yourReports.row.22222222-2222-2222-2222-222222222222").exists)
        XCTAssertTrue(report.scrollIntoView(in: app))
        report.tap()
        XCTAssertTrue(app.tab("My Reports").isSelected)
        XCTAssertTrue(app.element("reportDetail.sent").waitForExistence(timeout: 5))

        app.tab("Home").tap()
        let letter = app.element("home.yourReports.row.22222222-2222-2222-2222-222222222222")
        XCTAssertTrue(letter.scrollIntoView(in: app))
        letter.tap()
        XCTAssertTrue(app.element("letter.body").waitForExistence(timeout: 5))
    }

    @MainActor
    func testAboutCarriesTheDisclosureAndCredits() {
        let app = launchApp(route: "about")
        let disclosure = app.element("about.disclosure")
        XCTAssertTrue(disclosure.waitForExistence(timeout: 10))
        XCTAssertEqual(disclosure.label, "Buildings, grades, rents, and reports in this version are illustrative, made for a class project.")
        let landlords = app.element("about.landlords")
        XCTAssertTrue(landlords.scrollIntoView(in: app))
        XCTAssertTrue(app.staticTexts["PH 101 · Fall 2026 · Section 102 · Group 6"].exists)
        landlords.tap()
        XCTAssertTrue(app.element("landlords.list").waitForExistence(timeout: 5))
        let request = app.element("landlords.requestInspection")
        XCTAssertTrue(request.scrollIntoView(in: app))
    }
}
