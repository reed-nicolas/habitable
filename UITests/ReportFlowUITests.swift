import XCTest

/// Screen spec section 4, Flows B, C and D. The test runner can't read the pasteboard on iOS 27,
/// so Copy is checked by its "Copied" state.
final class ReportFlowUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    /// Flow B: from the building page's "Report a problem here" to My Reports.
    @MainActor
    func testReportFlow() {
        let app = launchApp(route: "building/larkspur-house")
        app.element("building.report").waitAndTap(timeout: 10)

        let banner = app.element("report.emergencySteps")
        let noHeat = app.element("report.problem.noHeat")
        XCTAssertTrue(noHeat.waitForExistence(timeout: 10))
        XCTAssertLessThan(banner.frame.minY, noHeat.frame.minY)
        noHeat.tap()

        XCTAssertTrue(app.element("report.tellLandlord").waitForExistence(timeout: 5))
        XCTAssertTrue(app.element("report.whenToReport").exists)
        XCTAssertFalse(app.element("signIn.continue").exists)
        app.element("report.continue").tap()

        XCTAssertTrue(app.element("report.building").waitForExistence(timeout: 5))
        XCTAssertTrue(app.element("report.building").label.contains("Larkspur House"))
        // The landlord picker comes before typing so no step depends on the keyboard going away.
        let priorContact = app.element("report.priorContact")
        priorContact.scrollIntoView(in: app)
        XCTAssertTrue(app.element("report.askLandlordFirst").exists)
        priorContact.tap()
        app.buttons["Yes, in writing"].firstMatch.waitAndTap()
        XCTAssertTrue(app.element("report.askLandlordFirst").waitForNonExistence(timeout: 2))

        let description = app.element("report.description")
        description.scrollIntoView(in: app)
        description.tap()
        description.typeText("The wall heater stopped working Sunday night.")
        app.dismissKeyboard()
        let privacy = app.element("report.privacy")
        privacy.scrollIntoView(in: app)
        XCTAssertTrue(privacy.label.contains("not your name"))
        let send = app.element("report.send")
        send.scrollIntoView(in: app)
        XCTAssertTrue(app.element("report.consent").label.contains("may publish the problem and month"))
        send.tap()

        app.element("signIn.continue").waitAndTap()
        XCTAssertTrue(app.element("report.sent").waitForExistence(timeout: 5))
        XCTAssertEqual(app.element("report.sent").label, "Sent to the ASUC Housing Commission.")

        app.element("report.cityRequest").tap()
        let summary = app.element("cityRequest.summary")
        XCTAssertTrue(summary.waitForExistence(timeout: 5))
        XCTAssertTrue(summary.label.contains("Larkspur House"))
        XCTAssertTrue(summary.label.contains("No heat"))
        let copy = app.element("cityRequest.copy")
        XCTAssertFalse(copy.isEnabled, "the City needs the street number")
        let number = app.element("cityRequest.streetNumber")
        number.tap()
        number.typeText("2420")
        app.dismissKeyboard()
        copy.tap()
        XCTAssertTrue(app.buttons["Copied"].waitForExistence(timeout: 2))

        app.navigationBars["City inspection request"].buttons.firstMatch.tap()
        app.element("report.done").waitAndTap()
        app.tab("My Reports").tap()
        let row = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'myReports.row.'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        XCTAssertTrue(app.element("reportDetail.sent").waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Mark as fixed"].exists)
        XCTAssertFalse(app.buttons["Mark as sent"].exists)
    }

    /// Flows C and D: write a letter from R2, then reopen it after a relaunch.
    @MainActor
    func testLetterFollowsDetailsAndPersists() {
        let store = newStorePath()
        let app = launchApp(route: "report/guidance/noHeat/larkspur-house", store: store)

        let writeLetter = app.element("report.writeLetter")
        XCTAssertTrue(writeLetter.waitForExistence(timeout: 10))
        // The pinned "Continue to report" covers this button until R2 scrolls.
        app.swipeUp()
        writeLetter.tap()
        let description = app.element("report.description")
        XCTAssertTrue(description.waitForExistence(timeout: 5))
        description.tap()
        description.typeText("The wall heater stopped working Sunday night.")
        app.dismissKeyboard()
        let makeLetter = app.element("report.makeLetter")
        makeLetter.scrollIntoView(in: app)
        makeLetter.tap()

        let body = app.element("letter.body")
        XCTAssertTrue(body.waitForExistence(timeout: 5))
        XCTAssertTrue(body.stringValue.contains("Larkspur House"))
        let name = app.element("letter.tenantName")
        name.tap()
        name.typeText("Jordan Lee")
        XCTAssertTrue(body.stringValue.contains("Jordan Lee"))

        app.element("letter.copy").tap()
        XCTAssertTrue(app.buttons["Copied"].waitForExistence(timeout: 2))

        app.element("letter.share").tap()
        let shareSheet = app.descendants(matching: .any)["ActivityListView"]
        XCTAssertTrue(shareSheet.waitForExistence(timeout: 5))
        app.dismissShareSheet()
        XCTAssertTrue(shareSheet.waitForNonExistence(timeout: 5))
        app.element("letter.done").waitAndTap()
        app.terminate()

        let relaunched = launchApp(route: "reports", store: store, reset: false)
        let row = relaunched.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Letter written'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.tap()
        let savedBody = relaunched.element("letter.body")
        XCTAssertTrue(savedBody.waitForExistence(timeout: 5))
        XCTAssertTrue(savedBody.stringValue.contains("Jordan Lee"))

        savedBody.tap()
        savedBody.typeText(" Thanks.")
        let savedName = relaunched.element("letter.tenantName")
        savedName.tap()
        savedName.typeText("X")
        XCTAssertTrue(savedBody.stringValue.contains("Thanks."))
        XCTAssertEqual(savedName.stringValue.count, "Jordan LeeX".count)
        XCTAssertFalse(savedBody.stringValue.contains(savedName.stringValue))

        relaunched.buttons["More"].tap()
        relaunched.buttons["Reset to suggested text"].waitAndTap()
        relaunched.buttons["Replace"].waitAndTap()
        XCTAssertTrue(savedBody.stringValue.contains(savedName.stringValue))
    }
}
