import XCTest

final class LaunchSmokeTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testLaunchShowsTheThreeTabs() {
        let app = launchApp()

        XCTAssertTrue(app.tab("Home").waitForExistence(timeout: 10))
        for title in ["Browse", "My Reports"] {
            XCTAssertTrue(app.tab(title).exists, "Missing tab \(title)")
        }

        app.tab("Browse").tap()
        XCTAssertTrue(app.element("browse.list").waitForExistence(timeout: 5))
        XCTAssertTrue(app.element("browse.row.pine-hollow").waitForExistence(timeout: 5))

        app.tab("My Reports").tap()
        XCTAssertTrue(app.navigationBars["My Reports"].waitForExistence(timeout: 5))
    }
}
