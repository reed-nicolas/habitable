import Foundation
import Testing
@testable import PH101SustainableHousing

/// Data spec section 11: checks run against the bundled catalog.
struct CatalogValidationTests {
    let catalog = TestCatalog.catalog

    private var allInspections: [(building: Building, inspection: Inspection)] {
        catalog.buildings.flatMap { building in building.inspections.map { (building, $0) } }
    }

    private var allFindings: [(inspection: Inspection, finding: Finding)] {
        allInspections.flatMap { pair in pair.inspection.findings.map { (pair.inspection, $0) } }
    }

    @Test func findingTitleAndLocationNeverShareAWord() {
        let ignored: Set<String> = ["a", "an", "the", "and", "of", "on", "in", "at", "to", "for", "near", "under"]
        func words(_ text: String) -> Set<String> {
            Set(text.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init)).subtracting(ignored)
        }
        for (_, finding) in allFindings {
            #expect(words(finding.title).isDisjoint(with: words(finding.location)), "\(finding.id)")
        }
    }

    @Test func structureAndReferences() {
        #expect(catalog.schemaVersion == 1)
        #expect(catalog.grading.categories.map(\.id) == CategoryID.allCases)
        #expect(catalog.grading.categories.reduce(0) { $0 + $1.weight } == 100)

        let idLists: [[String]] = [
            catalog.buildings.map(\.id), allInspections.map(\.inspection.id), allFindings.map(\.finding.id),
            catalog.buildings.flatMap(\.publicHistory).map(\.id), catalog.neighborhoods.map(\.id),
            catalog.reportProblems.map(\.id), catalog.problemGroups.map(\.id), catalog.healthExplainers.map(\.id),
            catalog.resources.map(\.id), catalog.resourceGroups.map(\.id), catalog.urgencyTiers.map(\.id.rawValue),
        ]
        for ids in idLists {
            #expect(Set(ids).count == ids.count, "Duplicate id in \(ids)")
        }

        #expect(catalog.sources.map(\.number) == Array(1...catalog.sources.count))
        let sourceNumbers = Set(catalog.sources.map(\.number))
        let explainers = Set(catalog.healthExplainers.map(\.id))
        let cited = allFindings.compactMap(\.finding.codeRef?.sourceNumber)
            + catalog.reportProblems.compactMap(\.mayRelateTo?.sourceNumber)
            + catalog.urgencyTiers.flatMap(\.sourceNumbers)
            + catalog.healthExplainers.flatMap(\.sourceNumbers)
            + catalog.resources.flatMap(\.sourceNumbers)
        #expect(Set(cited).isSubset(of: sourceNumbers))

        let linkedExplainers = allFindings.compactMap(\.finding.explainerId)
            + catalog.reportProblems.compactMap(\.explainerId)
            + catalog.grading.categories.flatMap(\.explainerIds)
        #expect(Set(linkedExplainers).isSubset(of: explainers))

        #expect(catalog.buildings.allSatisfy { catalog.neighborhood($0.neighborhoodId) != nil })
        #expect(catalog.reportProblems.allSatisfy { problem in catalog.problemGroups.contains { $0.id == problem.groupId } })
        #expect(catalog.reportProblems.allSatisfy { catalog.tier($0.tier) != nil })
        #expect(catalog.resources.allSatisfy { resource in catalog.resourceGroups.contains { $0.id == resource.groupId } })
    }

    @Test func inspections() {
        for (building, inspection) in allInspections {
            #expect(inspection.categories.count == 6, "\(inspection.id)")
            for category in catalog.grading.categories {
                #expect(inspection.result(category.id).total == category.checkCount, "\(inspection.id) \(category.id)")
            }
            #expect((1...building.unitsTotal).contains(inspection.scope.unitsInspected), "\(inspection.id)")
            #expect(inspection.inspectedOn <= catalog.snapshotDate, "\(inspection.id)")
            #expect(inspection.findings.allSatisfy { $0.observedOn <= catalog.snapshotDate })
        }
    }

    @Test func findingStatusRules() {
        for (inspection, finding) in allFindings {
            switch finding.status {
            case .open:
                #expect(finding.correctedOn == nil && finding.verifiedBy == nil, "\(finding.id)")
            case .correctedVerified:
                #expect(finding.correctedOn.map { $0 >= finding.observedOn } == true, "\(finding.id)")
                #expect(finding.verifiedBy != nil, "\(finding.id)")
            case .ownerReportsFixed:
                #expect(finding.correctedOn.map { $0 >= finding.observedOn } == true, "\(finding.id)")
                #expect(finding.verifiedBy == nil, "\(finding.id)")
            }
            #expect((finding.severity == .readiness) == (finding.readinessAspect != nil), "\(finding.id)")
            if finding.codeRef?.relation == .cited || finding.verifiedBy == .cityReinspection {
                #expect(inspection.basis.isCity, "\(finding.id)")
            }
        }
    }

    @Test func climateReadinessMatchesItsCategory() {
        for (_, inspection) in allInspections {
            let result = inspection.result(.smokeHeatReadiness)
            let assessed = result.passed + result.partial + result.failed
            let hasReadiness = inspection.climateReadiness != nil
            #expect(hasReadiness == (assessed > 0), "\(inspection.id)")
            if inspection.basis == .ownerChecklist { #expect(!hasReadiness, "\(inspection.id)") }
            guard let readiness = inspection.climateReadiness else { continue }
            let gaps = [readiness.smoke, readiness.heat].count { !$0.met }
            #expect(gaps <= result.partial + result.failed, "\(inspection.id)")
            for finding in inspection.findings where finding.severity == .readiness && !finding.isResolved {
                #expect(!readiness.aspect(finding.readinessAspect!).met, "\(finding.id)")
            }
        }
    }

    @Test func publicHistory() {
        let entries = catalog.buildings.flatMap(\.publicHistory)
        for entry in entries {
            #expect(entry.month == entry.reportedOn.yearMonth, "\(entry.id)")
            switch entry.status {
            case .resolved:
                #expect(entry.resolution != nil, "\(entry.id)")
                #expect(entry.resolvedOn.map { $0 >= entry.reportedOn } == true, "\(entry.id)")
            case .open:
                #expect(entry.resolution == nil && entry.resolvedOn == nil, "\(entry.id)")
            }
            if entry.resolution == .cityVerifiedFix { #expect(entry.verification == .cityVerified, "\(entry.id)") }
            if let reply = entry.ownerReply { #expect(reply.date >= entry.reportedOn, "\(entry.id)") }
        }
        #expect(entries.count { $0.ownerReply != nil } == 1)
    }

    @Test func primaryUnitTypeHasRent() {
        #expect(catalog.buildings.allSatisfy { $0.rent($0.primaryUnitType) != nil })
    }

    @Test func reinspectionRequests() {
        for raw in TestCatalog.rawBuildings {
            #expect(raw.keys.contains("reinspectionRequestedOn") && raw.keys.contains("reinspectionReason"))
        }
        for building in catalog.buildings {
            #expect((building.reinspectionRequestedOn == nil) == (building.reinspectionReason == nil), "\(building.id)")
            guard let requested = building.reinspectionRequestedOn, let reason = building.reinspectionReason else { continue }
            #expect(requested <= catalog.snapshotDate)
            #expect(building.inspections.contains { $0.basis.isFull && $0.inspectedOn < requested }, "\(building.id)")
            #expect(reason.hasPrefix("after "))
        }
    }

    @Test func contact() {
        let contact = catalog.contact
        #expect(contact.email.wholeMatch(of: /[^@\s]+@[^@\s]+\.[a-z]+/) != nil)
        #expect(TestCatalog.text.components(separatedBy: contact.email).count == 2)
        #expect(contact.requests.map(\.id) == ["question", "recordCorrection", "inspectionRequest", "ownerResponse"])
        #expect(contact.requests.map(\.subjectTag) == ["[Question]", "[Record correction]", "[Inspection request]", "[Owner response]"])
        for request in contact.requests {
            #expect(request.body.contains("{building}") == request.includesBuilding, "\(request.id)")
            #expect(!request.body.contains("@") && !request.body.contains("http"), "\(request.id)")
        }
    }

    @Test func requiredFixtureIDs() {
        let buildings = Set(catalog.buildings.map(\.id))
        let findings = Set(allFindings.map(\.finding.id))
        let history = Set(catalog.buildings.flatMap(\.publicHistory).map(\.id))
        #expect(buildings.isSuperset(of: ["larkspur-house", "quince-court", "alder-flats", "laurel-row", "wren-court"]))
        #expect(findings.isSuperset(of: [
            "larkspur-house-2026-10-heater", "larkspur-house-2026-10-mold", "larkspur-house-2026-10-smoke-plan",
            "larkspur-house-2026-11-leak", "quince-court-2026-08-cooling-plan", "alder-flats-2026-11-smoke-alarm",
        ]))
        #expect(history.isSuperset(of: ["larkspur-house-h1", "larkspur-house-h5"]))
        #expect(catalog.buildings.flatMap(\.publicHistory).first { $0.id == "larkspur-house-h5" }?.verification == .disputed)
    }
}
