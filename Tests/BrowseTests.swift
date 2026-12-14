import Foundation
import Testing
@testable import PH101SustainableHousing

/// Browse display copy (screen spec S3 to S7) and Browse state.
struct BrowseTextTests {
    private let grading = TestCatalog.catalog.grading

    @Test func compareCellsDropRepeatedWords() {
        let larkspur = TestCatalog.assessment("larkspur-house")
        let quince = TestCatalog.assessment("quince-court")
        #expect(larkspur.compareGrade == "B · 85/100")
        #expect(quince.compareGrade == "A · 92/100")
        #expect(larkspur.compareValue == (label: "Good", detail: "13% below Southside rents"))
        #expect(quince.compareValue == (label: "Fair", detail: "13% above Southside rents"))
        #expect(TestCatalog.assessment("alder-flats").compareValue == (label: "Unavailable", detail: "open safety issue"))
        #expect(TestCatalog.assessment("laurel-row").compareValue == (label: "Unavailable", detail: "not yet inspected"))
        #expect(TestCatalog.assessment("laurel-row").compareGrade == "Not yet inspected")
    }

    @Test func categoryValuesFollowTheGradeState() {
        let larkspur = TestCatalog.assessment("larkspur-house")
        let mold = grading.category(.moldMoisture)
        let value = larkspur.categoryValue(mold, grading: grading)
        #expect(value.text == "15/20")
        #expect(value.accessibility == "15 out of 20")
        #expect(value.fraction == 0.75)
        #expect(TestCatalog.assessment("quince-court").categoryValue(grading.category(.safety), grading: grading).text == "27.5/30")
        #expect(TestCatalog.assessment("laurel-row").categoryValue(mold, grading: grading).text == "Not inspected")
    }

    @Test func buildingDetailsLines() {
        let larkspur = TestCatalog.assessment("larkspur-house")
        #expect(larkspur.builtLine == "Built in the 1920s")
        #expect(larkspur.unitTypesLine == "2-bedroom and 1-bedroom units")
        #expect(TestCatalog.assessment("alder-flats").unitTypesLine == "Studios and 1-bedroom units")
        #expect(TestCatalog.assessment("wren-court").unitTypesLine == "1-bedroom units and studios")
        #expect(TestCatalog.assessment("sorrel-house").unitTypesLine == "2-bedroom and 3+ bedroom units")
        #expect(TestCatalog.assessment("elderberry-flats").unitTypesLine == "Studios")
        #expect(TestCatalog.assessment("laurel-row").unitTypesLine == "3+ bedroom units")
        #expect(larkspur.streetLine == "Haste St, Southside")
    }

    @Test func findingStatusLines() throws {
        let building = try #require(TestCatalog.catalog.building("larkspur-house"))
        let heater = try #require(building.finding("larkspur-house-2026-10-heater")).finding
        #expect(heater.fullStatus == "Corrected Oct 30, 2026 · verified by a Commission inspector")
        #expect(heater.shortStatus == "Corrected Oct 30, 2026 · verified")
        let noHeat = try #require(building.finding("larkspur-house-2024-11-no-heat")).finding
        #expect(noHeat.fullStatus.hasSuffix("· verified at a City follow-up visit"))
        let leak = try #require(building.finding("larkspur-house-2026-11-leak"))
        #expect(leak.finding.statusAndLocation == "Open · In a unit")
        #expect(leak.finding.codeLine == "May relate to Civil Code § 1941.1(a)(2)")
        #expect(leak.inspection.groupTitle == "City complaint inspection, Nov 2026")
    }

    @Test func historyLabels() throws {
        let entries = TestCatalog.assessment("larkspur-house").visibleHistory
        #expect(!entries.contains { $0.id == "larkspur-house-h5" })
        let leak = try #require(entries.first { $0.id == "larkspur-house-h4" })
        #expect(leak.title == "Leak · Nov 2026")
        #expect(leak.statusText == "Open")
        #expect(leak.verificationText == "City-verified")
        let resolved = try #require(entries.first { $0.id == "larkspur-house-h6" })
        #expect(resolved.statusText == "Resolved · tenant confirmed")
    }

    @Test func serialListUsesTheSerialComma() {
        #expect(serialList(["Larkspur House", "Quince Court"]) == "Larkspur House and Quince Court")
        #expect(serialList(["Larkspur House", "Quince Court", "Wren Court"]) == "Larkspur House, Quince Court, and Wren Court")
    }
}

@MainActor
struct BrowseStateTests {
    private func makeModel() -> AppModel {
        AppModel(catalog: TestCatalog.catalog, preferences: Preferences(defaults: UserDefaults(suiteName: "tests.\(UUID().uuidString)")!),
                 location: ReportsLocation(directory: temporaryDirectory()), fixedToday: CalendarDate(year: 2026, month: 12, day: 5))
    }

    @Test func compareKeepsSelectionOrderAndCapsAtThree() {
        let model = makeModel()
        for id in ["larkspur-house", "quince-court", "wren-court", "alder-flats"] {
            model.toggleCompare(id)
        }
        #expect(model.compareSelection == ["larkspur-house", "quince-court", "wren-court"])
        #expect(model.compareIsFull(excluding: "alder-flats"))
        #expect(!model.compareIsFull(excluding: "quince-court"))
        model.toggleCompare("quince-court")
        #expect(model.compareSelection == ["larkspur-house", "wren-court"])
    }

    @Test func searchAndNeighborhoodFilterCombine() {
        let model = makeModel()
        model.neighborhoodFilter = ["southside"]
        #expect(model.browseResults(search: "").map(\.id) == [
            "hawthorn-hall", "quince-court", "tanoak-terrace", "larkspur-house", "elderberry-flats", "sorrel-house",
            "bayberry-court", "yarrow-apartments", "madrone-apartments", "alder-flats", "manzanita-place", "laurel-row",
        ])
        #expect(model.browseResults(search: "haste").map(\.id) == ["larkspur-house"])
        #expect(model.browseResults(search: "Wren").isEmpty)
        #expect(model.searchMatches("Wren").map(\.id) == ["wren-court"], "filters, not the query, hide Wren")
        #expect(model.searchMatches("Elm").map(\.id) == ["sparrow-house", "juniper-court"])
        #expect(model.searchMatches("Zinnia").isEmpty)
        model.neighborhoodFilter = []
        #expect(model.browseResults(search: "northside").map(\.id) == ["pine-hollow", "wren-court", "toyon-house", "ceanothus-flats", "bluebell-flats"])
    }

    @Test func smallBuildingGroupsReportsBySeason() throws {
        let assessment = try TestCatalog.larkspur { building in
            building["unitsTotal"] = 6
            var history = building["publicHistory"] as! [[String: Any]]
            let index = history.firstIndex { $0["id"] as? String == "larkspur-house-h6" }!
            history[index]["category"] = "heating"
            history[index]["month"] = "2025-12"
            history[index]["reportedOn"] = "2025-12-10"
            history[index]["resolvedOn"] = "2025-12-20"
            building["publicHistory"] = history
        }
        #expect(assessment.isSmallBuilding)
        #expect(assessment.historyGroups.map(\.title) == ["Heating · Fall 2026", "Heating · Winter 2025 to 2026"])
        #expect(assessment.historyGroups.map(\.countLine) == ["3 reports · 1 resolved", "2 reports · 2 resolved"])
        #expect(assessment.summaryLine == nil, "a summary window that crosses the season groups could date one report")
    }
}
