import Foundation
import Testing
@testable import PH101SustainableHousing

/// Data spec 5, 7 and the rule tests in section 11, on synthetic buildings built from Larkspur House.
struct GradeRuleTests {
    private static let grade = "larkspur-house-2026-10"
    private static let complaint2026 = "larkspur-house-2026-11"
    private static let complaint2024 = "larkspur-house-2024-11"

    @Test func cityOnlyWithOpenCriticalIsPartial() throws {
        let assessment = try TestCatalog.larkspur { building in
            let city = building.inspection(Self.complaint2024)
            building["inspections"] = [city]
            building.editInspection(Self.complaint2024) { inspection in
                inspection.editFirstFinding { reopen(&$0) }
            }
        }
        #expect(assessment.state == .partial)
        #expect(assessment.isCityOnly)
        #expect(assessment.partialReasons == [.cityOnly])
        #expect(assessment.criticalLine == "Critical finding: no working heat")
        #expect(assessment.value == .unavailableOpenSafetyIssue)
        #expect(assessment.rowLine == .critical)
        #expect(assessment.rowSummary == "Partial inspection record · Inspected Nov 2024")
        #expect(assessment.basisLine == "Based on a City complaint inspection · Nov 2024")
        #expect(assessment.scopeLine == "1 of 12 units inspected. Common areas not inspected.")
        #expect(assessment.reinspectionRequestedOn == nil)
    }

    @Test func laterComplaintCriticalLeavesTheGrade() throws {
        let assessment = try TestCatalog.larkspur { building in
            building.editInspection(Self.complaint2026) { inspection in
                inspection.editFirstFinding { $0["severity"] = "critical" }
            }
        }
        #expect(assessment.grade == .b)
        #expect(assessment.displayedScore == 85)
        #expect(!assessment.capped)
        #expect(assessment.criticalLine == "Critical finding: water dripping through the kitchen ceiling")
        #expect(assessment.value == .unavailableOpenSafetyIssue)
        #expect(assessment.rowSummary == "Inspected Oct 2026")
        #expect(assessment.rowLine == .critical)
    }

    @Test func twoLaterComplaintsCountTogether() throws {
        let assessment = try TestCatalog.larkspur { building in
            var second = building.inspection(Self.complaint2026)
            second["id"] = "larkspur-house-2026-11b"
            second["inspectedOn"] = "2026-11-28"
            var findings = second["findings"] as! [[String: Any]]
            findings[0]["id"] = "larkspur-house-2026-11b-leak"
            findings[0]["observedOn"] = "2026-11-28"
            second["findings"] = findings
            building["inspections"] = (building["inspections"] as! [[String: Any]]) + [second]
        }
        #expect(assessment.sinceLastGradeLine == "Since the last grade: 2 new findings · 2 open")
        #expect(assessment.later.map(\.id) == ["larkspur-house-2026-11b", Self.complaint2026])
    }

    @Test func olderOpenCriticalCarriesForward() throws {
        let assessment = try TestCatalog.larkspur { building in
            building.editInspection(Self.complaint2024) { inspection in
                inspection.editFirstFinding { reopen(&$0) }
            }
        }
        #expect(assessment.grade == .b)
        #expect(!assessment.capped)
        #expect(assessment.criticalLine == "Critical finding: no working heat")
        #expect(assessment.topFinding?.id == "larkspur-house-2024-11-no-heat")
        #expect(assessment.value == .unavailableOpenSafetyIssue)
        #expect(assessment.sinceLastGradeLine == "Since the last grade: 1 new finding · 1 open")
    }

    @Test func laterRoutineInspectionCountsLikeAComplaint() throws {
        let assessment = try TestCatalog.larkspur { building in
            building.editInspection(Self.complaint2026) { $0["basis"] = "cityRoutine" }
        }
        #expect(assessment.sinceLastGradeLine == "Since the last grade: 1 new finding · 1 open")
        #expect(assessment.topFinding?.id == "larkspur-house-2026-11-leak")
    }

    @Test func criticalInTheGradingInspectionCapsAtC() throws {
        let assessment = try TestCatalog.larkspur { building in
            building.editInspection(Self.grade) { inspection in
                inspection.editFirstFinding { $0["severity"] = "critical" }
            }
        }
        #expect(assessment.grade == .c)
        #expect(assessment.capped)
        #expect(assessment.displayedScore == 85)
        #expect(assessment.capFinding?.id == "larkspur-house-2026-10-heater")
        // The heater fix is verified, so value isn't withheld; a C below area rent is Fair.
        #expect(assessment.value == .fair)
    }

    @Test func missingCommonAreasKeepTheRecordPartial() throws {
        let assessment = try TestCatalog.larkspur { building in
            building.editInspection(Self.grade) { $0["scope"] = ["unitsInspected": 3, "commonAreas": false] }
        }
        #expect(assessment.state == .partial)
        #expect(assessment.partialReasons == [.noCommonAreas])
        #expect(assessment.value == .unavailableNoFullGrade)
        #expect(assessment.rowSummary == "Partial inspection record · Inspected Oct 2026")
        #expect(assessment.displayedScore == nil)
    }

    @Test func lowCoverageAndMissingCriticalChecks() throws {
        let assessment = try TestCatalog.larkspur { building in
            building.editInspection(Self.grade) { inspection in
                var categories = inspection["categories"] as! [String: Any]
                categories["safety"] = ["passed": 0, "partial": 0, "failed": 0, "notAssessed": 6, "notApplicable": 0,
                                        "criticalChecksAssessed": false]
                inspection["categories"] = categories
            }
        }
        #expect(assessment.partialReasons == [.lowCoverage(percent: 70), .missingCritical])
        #expect(assessment.partialReasons.first?.text == "70% of checks assessed. A full grade needs 80%.")
    }

    @Test func staleRecordAgesOut() throws {
        let assessment = try TestCatalog.larkspur { building in
            building["inspections"] = [building.inspection(Self.grade)]
            building.editInspection(Self.grade) { $0["inspectedOn"] = "2025-06-04" }
        }
        #expect(assessment.state == .partial)
        #expect(assessment.partialReasons == [.stale(completeAtIssue: true)])
        #expect(assessment.inspectionResults.first?.result == .graded(.b, score: 85))
    }

    @Test func eighteenMonthsIsInclusive() throws {
        let assessment = try TestCatalog.larkspur { building in
            building.editInspection(Self.grade) { $0["inspectedOn"] = "2025-06-05" }
        }
        #expect(assessment.state == .graded)
    }

    @Test func notApplicableCategoryDropsOut() throws {
        let calculator = GradeCalculator(grading: TestCatalog.catalog.grading)
        let catalog = try TestCatalog.modified { object in
            var buildings = object["buildings"] as! [[String: Any]]
            buildings[0].editInspection(Self.grade) { inspection in
                var categories = inspection["categories"] as! [String: Any]
                categories["waterEfficiency"] = ["passed": 0, "partial": 0, "failed": 0, "notAssessed": 0, "notApplicable": 4,
                                                 "criticalChecksAssessed": false]
                inspection["categories"] = categories
            }
            object["buildings"] = buildings
        }
        let inspection = catalog.building("larkspur-house")!.inspections.first { $0.id == Self.grade }!
        let evaluation = calculator.evaluate(inspection, asOf: catalog.snapshotDate)
        // 80 of the remaining 95 points.
        #expect(abs(evaluation.score! - 8000.0 / 95) < 1e-9)
        #expect(evaluation.isComplete)
    }

    @Test func reinspectionHidesAfterANewerFullInspection() throws {
        let assessment = try TestCatalog.larkspur { building in
            building.editInspection(Self.grade) { $0["inspectedOn"] = "2026-12-03" }
        }
        #expect(assessment.reinspectionLine == nil)
        #expect(assessment.rowLine == .none)
    }

    @Test func valueNeedsCurrentAndSufficientRentData() throws {
        let stale = try TestCatalog.larkspur { building in
            building["unitRents"] = [["unitType": "twoBed", "rentPerBedroom": 1300, "sampleCount": 5, "asOf": "2025-11"]]
        }
        #expect(stale.value == .unavailableOutOfDate)
        #expect(stale.rowSummary == "Inspected Oct 2026")

        let thin = try TestCatalog.larkspur { building in
            building["unitRents"] = [["unitType": "twoBed", "rentPerBedroom": 1300, "sampleCount": 2, "asOf": "2026-08"]]
        }
        #expect(thin.value == .unavailableNotEnoughData)

        let typical = try TestCatalog.larkspur { building in
            building["unitRents"] = [["unitType": "twoBed", "rentPerBedroom": 1500, "sampleCount": 5, "asOf": "2026-08"]]
        }
        #expect(typical.value == .fair)
        #expect(typical.valueBucket == .typical)
        #expect(typical.rentComparison?.line == "About the same as comparable Southside rents · Aug 2026")
    }

    @Test func valueRunsPerUnitType() {
        let larkspur = TestCatalog.assessment("larkspur-house")
        let primary = larkspur.value(for: .twoBed)
        #expect(primary.state == larkspur.value && primary.bucket == larkspur.valueBucket)
        #expect(primary.comparison?.line == larkspur.rentComparison?.line)

        let oneBed = larkspur.value(for: .oneBed)
        #expect(oneBed.state.isRated)
        #expect(oneBed.comparison?.difference == -100 && oneBed.comparison?.percent == 5)
        #expect(larkspur.value(for: .studio).state == .unavailableNotEnoughData)
    }

    @Test func correctionsCountOnlyFixesAfterTheGrade() throws {
        #expect(TestCatalog.assessment("larkspur-house").correctionsLine == "Since the last grade: 1 finding corrected and verified")
        let sameDay = try TestCatalog.larkspur { building in
            building.editInspection("larkspur-house-2026-10") { inspection in
                var findings = inspection["findings"] as! [[String: Any]]
                let index = findings.firstIndex { $0["id"] as? String == "larkspur-house-2026-10-heater" }!
                findings[index]["correctedOn"] = "2026-10-14"
                inspection["findings"] = findings
            }
        }
        #expect(sameDay.correctionsLine == nil)
    }

    @Test func sortOrders() {
        let all = ["larkspur-house", "quince-court", "alder-flats", "laurel-row", "wren-court"].map(TestCatalog.assessment)
        #expect(BuildingSort.grade.sorted(all).map(\.id) == ["wren-court", "quince-court", "larkspur-house", "alder-flats", "laurel-row"])
        #expect(BuildingSort.rent.sorted(all).map(\.id) == ["laurel-row", "larkspur-house", "alder-flats", "quince-court", "wren-court"])
        #expect(BuildingSort.recentlyInspected.sorted(all).map(\.id) == ["alder-flats", "larkspur-house", "wren-court", "quince-court", "laurel-row"])
        #expect(BuildingSort.name.sorted(all).map(\.id) == ["alder-flats", "larkspur-house", "laurel-row", "quince-court", "wren-court"])
    }
}

private func reopen(_ finding: inout [String: Any]) {
    finding["status"] = "open"
    finding["correctedOn"] = NSNull()
    finding["verifiedBy"] = NSNull()
}
