import Foundation

struct Building: Decodable, Sendable, Identifiable {
    let id: String
    let name: String
    let street: String
    let neighborhoodId: String
    let location: Location
    let yearBuilt: Int
    let unitsTotal: Int
    let primaryUnitType: UnitType
    let unitRents: [UnitRent]
    let rentControl: RentControl
    let inspections: [Inspection]
    let publicHistory: [HistoryEntry]
    let reinspectionRequestedOn: CalendarDate?
    let reinspectionReason: String?

    struct Location: Decodable, Sendable {
        let latitude: Double
        let longitude: Double
    }

    func rent(_ unitType: UnitType) -> UnitRent? {
        unitRents.first { $0.unitType == unitType }
    }

    var pricedRents: [UnitRent] { unitRents.filter { $0.rentPerBedroom != nil } }

    func finding(_ id: String) -> (finding: Finding, inspection: Inspection)? {
        for inspection in inspections {
            if let finding = inspection.findings.first(where: { $0.id == id }) {
                return (finding, inspection)
            }
        }
        return nil
    }
}

struct UnitRent: Decodable, Sendable {
    let unitType: UnitType
    /// Nil when the catalog lists the unit type without a rent amount.
    let rentPerBedroom: Int?
    let sampleCount: Int
    let asOf: YearMonth
}

enum RentControl: String, Decodable, Sendable, CaseIterable {
    case fullyCovered, partiallyCovered, notCovered, unknownOrMixed
}

// MARK: - Inspections

enum InspectionBasis: String, Decodable, Sendable {
    case commission, voluntary, cityRoutine, cityComplaint, ownerChecklist

    /// Housing Commission inspections, the only kinds that can produce a grade.
    var isFull: Bool { self == .commission || self == .voluntary }
    var isCity: Bool { self == .cityRoutine || self == .cityComplaint }

    var kindName: String {
        switch self {
        case .commission: "Housing Commission inspection"
        case .voluntary: "Housing Commission inspection, owner requested"
        case .cityRoutine: "City routine inspection"
        case .cityComplaint: "City complaint inspection"
        case .ownerChecklist: "Owner checklist, not verified"
        }
    }

    var basisLine: String {
        switch self {
        case .commission: "Based on a Housing Commission inspection"
        case .voluntary: "Based on a Housing Commission inspection, owner requested"
        case .cityRoutine: "Based on a City routine inspection"
        case .cityComplaint: "Based on a City complaint inspection"
        case .ownerChecklist: "Owner self-inspection checklist"
        }
    }
}

struct Inspection: Decodable, Sendable, Identifiable {
    let id: String
    let inspectedOn: CalendarDate
    let basis: InspectionBasis
    let recordRef: String
    let scope: Scope
    let categories: [CategoryID: CategoryResult]
    let climateReadiness: ClimateReadiness?
    let findings: [Finding]

    struct Scope: Decodable, Sendable {
        let unitsInspected: Int
        let commonAreas: Bool
    }

    func result(_ category: CategoryID) -> CategoryResult {
        categories[category]!
    }

    /// Newest first, then by id: the order every rule uses.
    static func newestFirst(_ lhs: Inspection, _ rhs: Inspection) -> Bool {
        lhs.inspectedOn != rhs.inspectedOn ? lhs.inspectedOn > rhs.inspectedOn : lhs.id < rhs.id
    }
}

struct CategoryResult: Decodable, Sendable {
    let passed: Int
    let partial: Int
    let failed: Int
    let notAssessed: Int
    let notApplicable: Int
    let criticalChecksAssessed: Bool

    var total: Int { passed + partial + failed + notAssessed + notApplicable }
}

struct ClimateReadiness: Decodable, Sendable {
    let smoke: Aspect
    let heat: Aspect

    struct Aspect: Decodable, Sendable {
        let met: Bool
        let text: String
    }

    func aspect(_ kind: ReadinessAspect) -> Aspect {
        kind == .smoke ? smoke : heat
    }
}

// MARK: - Findings

enum Severity: String, Decodable, Sendable {
    case critical, standard, readiness
}

enum ReadinessAspect: String, Decodable, Sendable {
    case smoke, heat
}

enum FindingStatus: String, Decodable, Sendable {
    case open, correctedVerified, ownerReportsFixed
}

enum VerifiedBy: String, Decodable, Sendable {
    case cityReinspection, inspector
}

struct Finding: Decodable, Sendable, Identifiable {
    let id: String
    let title: String
    let shortTitle: String?
    let category: CategoryID
    let location: String
    let severity: Severity
    let readinessAspect: ReadinessAspect?
    let status: FindingStatus
    let observedOn: CalendarDate
    let correctedOn: CalendarDate?
    let verifiedBy: VerifiedBy?
    let healthImpact: String
    let recordText: String
    let codeRef: CodeReference?
    let explainerId: String?

    var isResolved: Bool { status == .correctedVerified }

    struct CodeReference: Decodable, Sendable {
        let sourceNumber: Int
        let law: String
        let section: String
        let relation: Relation

        enum Relation: String, Decodable, Sendable {
            case cited, mayRelate
        }
    }
}

// MARK: - Public student history

enum IssueCategory: String, Codable, Sendable, CaseIterable {
    case heating, hotWater, plumbing, waterLeak, moldDamp, pests, alarms, gasElectrical, fire, structure, cooling, smoke, paint, other

    var displayName: String {
        switch self {
        case .heating: "Heating"
        case .hotWater: "Hot water"
        case .plumbing: "Plumbing"
        case .waterLeak: "Leak"
        case .moldDamp: "Mold or damp"
        case .pests: "Pests"
        case .alarms: "Smoke or CO alarm"
        case .gasElectrical: "Gas or electrical"
        case .fire: "Fire"
        case .structure: "Structure"
        case .cooling: "Cooling"
        case .smoke: "Smoke"
        case .paint: "Peeling paint"
        case .other: "Other"
        }
    }
}

struct HistoryEntry: Decodable, Sendable, Identifiable {
    let id: String
    let category: IssueCategory
    let month: YearMonth
    let reportedOn: CalendarDate
    let status: Status
    let verification: Verification
    let resolution: Resolution?
    let resolvedOn: CalendarDate?
    let ownerReply: OwnerReply?

    enum Status: String, Decodable, Sendable {
        case open, resolved
    }

    enum Verification: String, Decodable, Sendable {
        case tenantReported, cityVerified, disputed
    }

    enum Resolution: String, Decodable, Sendable {
        case tenantConfirmed, cityVerifiedFix
    }

    struct OwnerReply: Decodable, Sendable {
        let date: CalendarDate
        let text: String
    }
}
