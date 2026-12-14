import XCTest

/// Screen spec section 4, flows A, E, F and G.
final class BrowseFlowTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    /// Flow A: from Home, filter, compare, then the building and a finding.
    @MainActor
    func testShopperComparesAndOpensTheBuilding() {
        let app = launchApp()
        let find = app.element("home.findApartment")
        XCTAssertTrue(find.waitForExistence(timeout: 10))
        find.tap()

        app.element("browse.filters").tap()
        let southside = app.element("filters.neighborhood.southside")
        XCTAssertTrue(southside.waitForExistence(timeout: 5))
        southside.switches.firstMatch.tap()
        app.element("filters.apply").tap()

        app.element("browse.compareToggle.larkspur-house").tap()
        app.element("browse.compareToggle.quince-court").tap()
        let accessory = app.element("browse.compareAccessory")
        XCTAssertTrue(accessory.staticTexts["Larkspur House and Quince Court"].waitForExistence(timeout: 5))
        accessory.buttons["Compare (2)"].tap()

        XCTAssertTrue(app.element("compare.column.larkspur-house").waitForExistence(timeout: 5))
        XCTAssertTrue(app.element("compare.column.quince-court").exists)
        expect(app.element("compare.row.grade"), contains: ["Grade B, 85 out of 100", "Grade A, 92 out of 100"])
        expect(app.element("compare.row.readiness"), contains: ["no filtration plan", "no cooling plan"])
        expect(app.element("compare.row.value"), contains: ["Good · 13% below Southside rents", "Fair · 13% above Southside rents"])
        app.element("compare.done").tap()

        app.element("browse.row.larkspur-house").tap()
        expect(app.element("building.gradeCard"), contains: ["Grade B, 85 out of 100"])
        expect(app.element("building.topFinding"), contains: ["Water dripping through the kitchen ceiling"])
        XCTAssertTrue(app.element("building.readiness.smoke").scrollIntoView(in: app))

        let heater = app.element("building.finding.larkspur-house-2026-10-heater").firstMatch
        XCTAssertTrue(heater.scrollIntoView(in: app))
        heater.tap()
        XCTAssertTrue(app.staticTexts["Corrected Oct 30, 2026 · verified by a Commission inspector"].waitForExistence(timeout: 5))
        app.navigationBars["Finding"].buttons.firstMatch.tap()

        XCTAssertTrue(app.element("history.ownerReply.larkspur-house-h1").scrollIntoView(in: app))
        XCTAssertFalse(app.element("history.row.larkspur-house-h5").exists)
    }

    /// Flow F: a favorite needs no sign-in and shows on Home and at the top of Browse.
    @MainActor
    func testFavoriteShowsEverywhere() {
        let app = launchApp(route: "building/larkspur-house")
        app.element("building.favorite").waitAndTap()

        app.tab("Home").tap()
        XCTAssertTrue(app.element("home.favorites.row.larkspur-house").waitForExistence(timeout: 5))
        app.tab("Browse").tap()
        if !app.element("browse.list").exists {
            app.navigationBars.buttons.firstMatch.tap()
        }
        XCTAssertTrue(app.element("browse.favorites.row.larkspur-house").waitForExistence(timeout: 5))
    }

    /// Flow G: the critical line wins in rows, and the building page shows the callout.
    @MainActor
    func testCriticalRowAndCallout() {
        let app = launchApp(route: "browse/southside")
        let larkspur = app.element("browse.row.larkspur-house")
        XCTAssertTrue(larkspur.waitForExistence(timeout: 10))
        for text in ["Good value · Inspected Oct 2026", "Commission reinspection requested · Dec 2"] {
            XCTAssertTrue(larkspur.label.contains(text), "Larkspur row lacks \(text): \(larkspur.label)")
        }
        let alder = app.element("browse.row.alder-flats")
        XCTAssertTrue(alder.scrollIntoView(in: app))
        for text in ["Grade C", "Inspected Nov 2026", "Critical finding: smoke alarm missing"] {
            XCTAssertTrue(alder.label.contains(text), "Alder row lacks \(text): \(alder.label)")
        }
        XCTAssertFalse(alder.label.contains("value"))
        alder.tap()
        expect(app.element("building.critical"), contains: ["Smoke alarm missing in the hallway near bedrooms", "In a unit"])
    }

    /// S3 map mode: a pin opens the building through the same navigation as a row, and List afterward shows the list.
    @MainActor
    func testMapPinOpensTheBuilding() {
        let app = launchApp(route: "browse")
        let picker = app.element("browse.modePicker")
        XCTAssertTrue(picker.waitForExistence(timeout: 10))
        picker.buttons["Map"].tap()
        XCTAssertTrue(app.element("browse.map").waitForExistence(timeout: 5))

        app.element("browse.map.pin.sparrow-house").waitAndTap()
        expect(app.element("building.gradeCard"), contains: ["Grade A, 91 out of 100"])

        app.navigationBars["Sparrow House"].buttons.firstMatch.tap()
        picker.buttons["List"].waitAndTap()
        XCTAssertTrue(app.element("browse.list").waitForExistence(timeout: 5))
        XCTAssertFalse(app.navigationBars["Sparrow House"].waitForExistence(timeout: 2))
    }

    /// Checks the element's own label or the text inside it.
    @MainActor
    private func expect(_ element: XCUIElement, contains texts: [String], file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: 10), "Missing \(element)", file: file, line: line)
        let text = ([element.label] + element.descendants(matching: .any).allElementsBoundByIndex.map(\.label)).joined(separator: "\n")
        for expected in texts {
            XCTAssertTrue(text.contains(expected), "Expected \(expected) in \(text)", file: file, line: line)
        }
    }
}
