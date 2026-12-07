import XCTest

/// Launches on its own store folder and settings, so tests never share data. Pass a test's `store` again to relaunch onto its saved data.
@MainActor
func launchApp(route: String? = nil, fixtures: [String] = [], store: String = newStorePath(), reset: Bool = true) -> XCUIApplication {
    let app = XCUIApplication()
    app.launchArguments = ["-uiTestStore", store, "-demoToday", "2026-12-05"]
        + (reset ? ["-demoReset", "YES"] : [])
        + fixtures.flatMap { ["-demoFixture", $0] }
        + (route.map { ["-demoRoute", $0] } ?? [])
    app.launch()
    return app
}

func newStorePath() -> String {
    FileManager.default.temporaryDirectory.appending(path: "uitest-\(UUID().uuidString)").path
}

extension XCUIApplication {
    @MainActor
    func element(_ identifier: String) -> XCUIElement {
        descendants(matching: .any)[identifier].firstMatch
    }

    /// iPhone shows a bottom tab bar; the iPad's tab bar at the top isn't exposed as one.
    @MainActor
    func tab(_ title: String) -> XCUIElement {
        tabBars.firstMatch.exists ? tabBars.buttons[title] : buttons[title].firstMatch
    }

    /// The iPad keyboard has a hide key; on iPhone a downward swipe dismisses it from the form.
    @MainActor
    func dismissKeyboard() {
        let keys = keyboards.descendants(matching: .any).matching(identifier: "Hide keyboard").allElementsBoundByIndex
        if let hide = keys.first(where: \.isHittable) {
            hide.tap()
        } else if keyboards.firstMatch.exists {
            swipeDown()
        }
    }

    /// The share sheet is a popover on iPad and a sheet on iPhone.
    @MainActor
    func dismissShareSheet() {
        let outside = otherElements["PopoverDismissRegion"].firstMatch
        if outside.exists { outside.tap() } else { swipeDown(velocity: .fast) }
    }
}

extension XCUIElement {
    var stringValue: String { value as? String ?? "" }

    @MainActor
    func waitAndTap(timeout: TimeInterval = 5) {
        XCTAssertTrue(waitForExistence(timeout: timeout), "Missing \(self)")
        tap()
    }

    /// Swipes until the element is on screen, which also loads lazy rows. An element above the visible area scrolls down;
    /// anything else, including rows not loaded yet, scrolls up.
    @MainActor
    @discardableResult
    func scrollIntoView(in app: XCUIApplication) -> Bool {
        for _ in 0..<12 where !(exists && isHittable) {
            if exists, frame.maxY < app.windows.firstMatch.frame.midY {
                app.swipeDown()
            } else {
                app.swipeUp()
            }
        }
        return exists && isHittable
    }
}
