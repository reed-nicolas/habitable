import Foundation
import Testing
@testable import PH101SustainableHousing

/// Data spec 3.16 and 11: every bundled building's computed state matches its `testExpectations`.
struct FixtureExpectationTests {
    struct Expectations: Decodable {
        let state: String
        let grade: String?
        let score: Double?
        let capped: Bool
        let weightedCoverage: Double
        let partialReasons: [String]
        let valueLabel: String
        let valueBucket: String?
        let comparisonLine: String?
        let summaryLine: String?
        let readinessLine: String
        let criticalLine: String?
        let sinceLastGradeLine: String?
        let rowSummary: String
        let rowLine: String
        let topFindingId: String?
        let historyStates: [String: String]
    }

    struct Fixture: Decodable, CustomTestStringConvertible {
        let id: String
        let testExpectations: Expectations

        var testDescription: String { id }
    }

    static let fixtures: [Fixture] = {
        struct Root: Decodable { let buildings: [Fixture] }
        return try! JSONDecoder().decode(Root.self, from: TestCatalog.data).buildings
    }()

    @Test(arguments: fixtures)
    func matchesExpectations(_ fixture: Fixture) {
        let expected = fixture.testExpectations
        let actual = TestCatalog.assessment(fixture.id)

        #expect(actual.state.rawValue == expected.state)
        #expect(actual.grade?.rawValue == expected.grade)
        #expect(actual.state == .graded ? actual.evaluation?.score == expected.score : expected.score == nil)
        #expect(actual.capped == expected.capped)
        #expect(abs((actual.evaluation?.weightedCoverage ?? 0) - expected.weightedCoverage) < 1e-9)
        #expect(actual.partialReasons.map(\.key) == expected.partialReasons)
        #expect(actual.value.rawValue == expected.valueLabel)
        #expect(actual.valueBucket?.rawValue == expected.valueBucket)
        #expect(actual.rentComparison?.line == expected.comparisonLine)
        #expect(actual.summaryLine == expected.summaryLine)
        if let readiness = actual.basis?.climateReadiness, actual.state != .notInspected {
            #expect("Smoke: \(readiness.smoke.text) · Heat: \(readiness.heat.text)" == expected.readinessLine)
        } else {
            #expect(actual.readinessLine == expected.readinessLine)
        }
        #expect(actual.criticalLine == expected.criticalLine)
        #expect(actual.sinceLastGradeLine == expected.sinceLastGradeLine)
        #expect(actual.rowSummary == expected.rowSummary)
        #expect(actual.rowLine.rawValue == expected.rowLine)
        #expect(actual.topFinding?.id == expected.topFindingId)
        let history = Dictionary(uniqueKeysWithValues: actual.inspectionResults.map { ($0.inspection.id, $0.result.key) })
        #expect(history == expected.historyStates)
    }

    @Test func larkspurGradeCard() {
        let larkspur = TestCatalog.assessment("larkspur-house")
        #expect(larkspur.stateText == "Grade B")
        #expect(larkspur.displayedScore == 85)
        #expect(larkspur.badgeAccessibilityLabel == "Grade B, 85 out of 100")
        #expect(larkspur.basisLine == "Based on a Housing Commission inspection · Oct 2026")
        #expect(larkspur.scopeLine == "3 of 12 units and common areas inspected")
        #expect(larkspur.correctionsLine == "Since the last grade: 1 finding corrected and verified")
        #expect(larkspur.reinspectionLine == "Commission reinspection requested · Dec 2")
        #expect(larkspur.primaryRent?.rentLine == "$1,300 per bedroom, 2-bedroom units")
        #expect(larkspur.primaryRent?.asOfLine == "Rent as of Aug 2026")
        #expect(larkspur.visibleHistory.map(\.id).contains("larkspur-house-h5") == false)
        #expect(larkspur.inspectionResults.map(\.result.text) == [
            "No grade (City visit) · 1 finding", "Grade B · 85/100", "No grade (City visit) · 1 finding",
        ])
    }

    @Test func quinceCorrectionsLine() {
        #expect(TestCatalog.assessment("quince-court").correctionsLine
            == "Since the last grade: 1 finding corrected and verified, 1 owner-reported fix not yet verified")
    }

    @Test func alderCriticalFindingStaysOnTheGrade() {
        let alder = TestCatalog.assessment("alder-flats")
        #expect(alder.stateText == "Grade C")
        #expect(alder.displayedScore == 71)
        #expect(alder.openCriticals.map(\.id) == ["alder-flats-2026-11-smoke-alarm"])
        #expect(alder.value.text == "Value for rent unavailable · open safety issue")
        #expect(alder.rowLine == .critical)
        #expect(alder.criticalLine == "Critical finding: smoke alarm missing")
    }

    @Test func laurelRowIsNotInspected() {
        let laurel = TestCatalog.assessment("laurel-row")
        #expect(laurel.stateText == "Not yet inspected")
        #expect(laurel.ownerChecklist?.id == "laurel-row-2026-06")
        #expect(laurel.basisFindings.isEmpty)
        #expect(laurel.value.text == "Rent shown without a value label until this building is inspected.")
    }

    @Test func basisFindingsFollowTheFindingsOrder() {
        #expect(TestCatalog.assessment("larkspur-house").basisFindings.map(\.id) == [
            "larkspur-house-2026-10-mold", "larkspur-house-2026-10-smoke-plan", "larkspur-house-2026-10-heater",
        ])
        #expect(TestCatalog.assessment("quince-court").basisFindings.map(\.id) == [
            "quince-court-2026-08-cooling-plan", "quince-court-2026-08-weatherstripping", "quince-court-2026-08-handrail",
        ])
    }
}
