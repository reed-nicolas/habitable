#if DEBUG
import Foundation
import os

/// Where a DEBUG route opens the report flow (screen spec section 4).
enum DemoReportEntry: Equatable {
    case guidance(problemID: String)
    case form(IssueDetails)
    case whatHappensNext(reportID: UUID)
}

/// Screen spec section 4: launch arguments for agent verification and UI tests. Ignored in Release.
struct DemoLaunch {
    enum Fixture: String {
        case reports, compare, favorites
    }

    static let reportID = UUID(uuidString: "11111111-1111-1111-1111-111111111111")!
    static let letterID = UUID(uuidString: "22222222-2222-2222-2222-222222222222")!
    static let fixtureBuildingID = "larkspur-house"

    /// A separate store folder, with its own settings, so UI tests never touch the student's data.
    var uiTestStore: String?
    var reset = false
    var signedIn = false
    var today: CalendarDate?
    var fixtures: Set<Fixture> = []
    var route: String?

    init(arguments: [String]) {
        func flag(_ name: String) -> Bool { value(name) == "YES" }
        func value(_ name: String) -> String? {
            arguments.firstIndex(of: name).flatMap { arguments.indices.contains($0 + 1) ? arguments[$0 + 1] : nil }
        }
        uiTestStore = value("-uiTestStore")
        reset = flag("-demoReset")
        signedIn = flag("-demoSignedIn")
        today = value("-demoToday").flatMap(CalendarDate.init)
        // -demoFixture may repeat.
        fixtures = Set(arguments.indices.compactMap { index in
            arguments[index] == "-demoFixture" && arguments.indices.contains(index + 1)
                ? Fixture(rawValue: arguments[index + 1]) : nil
        })
        route = value("-demoRoute")
    }

    @MainActor
    func makeModel(catalog: Catalog) -> AppModel {
        let (preferences, location) = storage()
        if reset {
            preferences.reset()
            try? location.deleteAll()
        }
        if signedIn || route == "report/next" {
            preferences.isSignedIn = true
        } else if route == "report/form" {
            // A reused store may still be signed in; this route shows the sign-in step unless asked otherwise.
            preferences.isSignedIn = false
        }
        if fixtures.contains(.favorites) { preferences.favoriteIDs = [Self.fixtureBuildingID, "quince-court"] }

        var sentReportID: UUID?
        if fixtures.contains(.reports) || route == "report/next" {
            var file = (try? location.load()) ?? ReportsFile()
            if fixtures.contains(.reports) { seedFixtureReport(into: &file, catalog: catalog) }
            if route == "report/next" { sentReportID = sendFixtureDraft(into: &file) }
            try? location.save(file)
        }

        let model = AppModel(catalog: catalog, preferences: preferences, location: location, fixedToday: today)
        if fixtures.contains(.compare) { model.compareSelection = [Self.fixtureBuildingID, "quince-court"] }
        if let sentReportID {
            model.demoReportEntry = .whatHappensNext(reportID: sentReportID)
            model.present(.reportFlow(prefillBuildingID: Self.fixtureBuildingID))
        } else if let route {
            DemoRouter(model: model).open(route)
        }
        return model
    }

    static var fixtureDetails: IssueDetails {
        IssueDetails(
            building: .catalog(buildingId: fixtureBuildingID),
            unit: nil,
            problemId: "noHeat",
            issueCategory: .heating,
            urgencyTier: .urgent,
            startedOn: CalendarDate(year: 2026, month: 11, day: 30),
            description: "The wall heater stopped working Sunday night. The bedroom is 58°F in the morning.",
            priorContact: PriorContact(kind: .verbal, date: CalendarDate(year: 2026, month: 12, day: 1))
        )
    }

    private func storage() -> (Preferences, ReportsLocation) {
        if let uiTestStore {
            let directory = URL(filePath: uiTestStore, directoryHint: .isDirectory)
            return (Preferences(defaults: UserDefaults(suiteName: "ph101.uitest.\(directory.lastPathComponent)")!),
                    ReportsLocation(directory: directory))
        }
        return (Preferences(defaults: .standard), .applicationSupport)
    }

    private func seedFixtureReport(into file: inout ReportsFile, catalog: Catalog) {
        let reportedOn = CalendarDate(year: 2026, month: 12, day: 5)
        let report = Report(id: Self.reportID, reportedAt: reportedOn.date, details: Self.fixtureDetails, attachments: [])
        let composer = LetterComposer(catalog: catalog)
        var letter = composer.makeLetter(
            id: Self.letterID, from: Self.fixtureDetails, reportId: Self.reportID, now: reportedOn.date, today: reportedOn
        )
        letter.tenantName = "Jordan Lee"
        letter.tenantAddress = "2420 Haste St"
        letter.refreshSuggestedText(using: composer)
        file.reports.removeAll { $0.id == Self.reportID }
        file.letters.removeAll { $0.id == Self.letterID }
        file.reports.append(report)
        file.letters.append(letter)
    }

    private func sendFixtureDraft(into file: inout ReportsFile) -> UUID {
        let report = Report(id: UUID(), reportedAt: (today ?? CalendarDate(.now)).date, details: Self.fixtureDetails, attachments: [])
        file.reports.append(report)
        return report.id
    }
}

/// Opens a `-demoRoute` through the same navigation state that taps use.
@MainActor
private struct DemoRouter {
    let model: AppModel

    func open(_ route: String) {
        let parts = route.split(separator: "/").map(String.init)
        let catalog = model.catalog
        switch parts.first {
        case "browse":
            openBrowse(parts.dropFirst().first)
        case "building":
            guard let id = parts.at(1), catalog.building(id) != nil else { return unknown(parts.at(1), tab: .browse) }
            model.openBuilding(id)
        case "finding":
            guard let id = parts.at(1), let findingID = parts.at(2), catalog.building(id)?.finding(findingID) != nil
            else { return unknown(parts.at(2) ?? parts.at(1), tab: .browse) }
            model.openBuilding(id)
            model.browsePath = [.finding(buildingID: id, findingID: findingID)]
        case "compare":
            let ids = parts.at(1)?.split(separator: ",").map(String.init) ?? []
            if let missing = ids.first(where: { catalog.building($0) == nil }) { return unknown(missing, tab: .browse) }
            model.selectedTab = .browse
            model.compareSelection = Array(ids.prefix(3))
            model.present(.compare)
        case "ratings":
            openHome(.ratings(section: parts.at(1) == "value" ? .value : nil))
        case "about":
            openHome(.about)
        case "explainer" where parts.at(1) == AppRoute.allExplainersID:
            openHome(.explainer(id: AppRoute.allExplainersID))
        case "report":
            openReportFlow(Array(parts.dropFirst()))
        case "reports":
            guard let idText = parts.at(1) else { return model.selectedTab = .myReports }
            guard let id = UUID(uuidString: idText), model.report(id) != nil else { return unknown(idText, tab: .myReports) }
            model.openMyItem(.report(id))
        case "letter":
            guard let id = parts.at(1).flatMap(UUID.init), model.letter(id) != nil else { return unknown(parts.at(1), tab: .myReports) }
            model.openMyItem(.letter(id))
        case "cityRequest":
            guard let id = parts.at(1).flatMap(UUID.init), let report = model.report(id) else { return unknown(parts.at(1), tab: .myReports) }
            model.openMyItem(.report(id))
            model.myReportsPath = [.cityRequest(details: report.details)]
        default:
            unknown(route, tab: .home)
        }
    }

    private func openHome(_ route: AppRoute) {
        model.selectedTab = .home
        model.homePath = [route]
    }

    private func openBrowse(_ option: String?) {
        model.selectedTab = .browse
        switch option {
        case nil: break
        case "map": model.browseMode = .map
        case let id? where model.catalog.neighborhood(id) != nil: model.neighborhoodFilter = [id]
        case let id?: unknown(id, tab: .browse)
        }
    }

    private func openReportFlow(_ parts: [String]) {
        let catalog = model.catalog
        switch parts.first {
        case "new":
            if let id = parts.at(1), catalog.building(id) == nil { return unknown(id, tab: .home) }
            model.present(.reportFlow(prefillBuildingID: parts.at(1)))
        case "guidance":
            guard let problemID = parts.at(1), catalog.problem(problemID) != nil else { return unknown(parts.at(1), tab: .home) }
            if let id = parts.at(2), catalog.building(id) == nil { return unknown(id, tab: .home) }
            model.demoReportEntry = .guidance(problemID: problemID)
            model.present(.reportFlow(prefillBuildingID: parts.at(2)))
        case "form":
            model.demoReportEntry = .form(DemoLaunch.fixtureDetails)
            model.present(.reportFlow(prefillBuildingID: DemoLaunch.fixtureBuildingID))
        default:
            unknown(parts.joined(separator: "/"), tab: .home)
        }
    }

    /// An unknown id opens the owning tab's root instead of crashing.
    private func unknown(_ id: String?, tab: AppTab) {
        Logger.app.error("Unknown route id: \(id ?? "", privacy: .public)")
        model.selectedTab = tab
    }
}

private extension Array {
    func at(_ index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
#endif
