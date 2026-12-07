import Foundation

struct Catalog: Decodable, Sendable {
    let schemaVersion: Int
    let snapshotDate: CalendarDate
    let isSample: Bool
    let contact: Contact
    let grading: Grading
    let valueForRent: ValueConfig
    let neighborhoods: [Neighborhood]
    let buildings: [Building]
    let urgencyTiers: [UrgencyTier]
    let problemGroups: [Group]
    let reportProblems: [ReportProblem]
    let healthExplainers: [HealthExplainer]
    let resourceGroups: [Group]
    let resources: [Resource]
    let sources: [Source]

    struct Group: Decodable, Sendable, Identifiable {
        let id: String
        let title: String
    }

    func building(_ id: String) -> Building? { buildings.first { $0.id == id } }
    func neighborhood(_ id: String) -> Neighborhood? { neighborhoods.first { $0.id == id } }
    func problem(_ id: String) -> ReportProblem? { reportProblems.first { $0.id == id } }
    func tier(_ id: UrgencyTier.ID) -> UrgencyTier? { urgencyTiers.first { $0.id == id } }
    func explainer(_ id: String) -> HealthExplainer? { healthExplainers.first { $0.id == id } }
    func resource(_ id: String) -> Resource? { resources.first { $0.id == id } }
    func source(_ number: Int) -> Source? { sources.first { $0.number == number } }
}

// MARK: - Grading and value configuration

enum Grade: String, Codable, Sendable, Comparable, CaseIterable {
    case a = "A", b = "B", c = "C"

    /// A sorts before B before C: smaller is better.
    static func < (lhs: Grade, rhs: Grade) -> Bool {
        allCases.firstIndex(of: lhs)! < allCases.firstIndex(of: rhs)!
    }
}

enum CategoryID: String, Codable, Sendable, CodingKeyRepresentable, CaseIterable {
    case safety, moldMoisture, pests, energyHeating, smokeHeatReadiness, waterEfficiency
}

struct Grading: Decodable, Sendable {
    let thresholds: Thresholds
    let criticalCap: Grade
    let partialCredit: Double
    let coverage: Coverage
    let categories: [GradingCategory]

    struct Thresholds: Decodable, Sendable {
        let a: Int
        let b: Int

        enum CodingKeys: String, CodingKey {
            case a = "A", b = "B"
        }
    }

    struct Coverage: Decodable, Sendable {
        let minWeightedCoverage: Double
        let maxAgeMonths: Int
    }

    func category(_ id: CategoryID) -> GradingCategory {
        categories.first { $0.id == id }!
    }
}

struct GradingCategory: Decodable, Sendable, Identifiable {
    let id: CategoryID
    let name: String
    let weight: Int
    let checkCount: Int
    let hasCriticalChecks: Bool
    let exampleChecks: [String]
    let explainerIds: [String]
}

enum ValueBucket: String, Codable, Sendable {
    case below, typical, above
}

struct ValueConfig: Decodable, Sendable {
    let belowMaxPercent: Int
    let typicalMaxPercent: Int
    let minComparableCount: Int
    let minBuildingRentCount: Int
    let maxRentAgeMonths: Int
    let matrix: [String: [String: ValueState]]

    func label(grade: Grade, bucket: ValueBucket) -> ValueState {
        matrix[grade.rawValue]![bucket.rawValue]!
    }
}

// MARK: - Neighborhoods and rents

enum UnitType: String, Codable, Sendable, CaseIterable {
    case studio, oneBed, twoBed, threeBedPlus

    /// "studios", "1-bedroom units"
    var unitsName: String {
        switch self {
        case .studio: "studios"
        case .oneBed: "1-bedroom units"
        case .twoBed: "2-bedroom units"
        case .threeBedPlus: "3+ bedroom units"
        }
    }
}

struct Neighborhood: Decodable, Sendable, Identifiable {
    let id: String
    let name: String
    let comparables: [ComparableRent]

    struct ComparableRent: Decodable, Sendable {
        let unitType: UnitType
        let medianRentPerBedroom: Int
        let count: Int
        let asOf: YearMonth
    }

    func comparable(_ unitType: UnitType) -> ComparableRent? {
        comparables.first { $0.unitType == unitType }
    }
}

// MARK: - Contact

struct Contact: Decodable, Sendable {
    let email: String
    let requests: [Request]

    struct Request: Decodable, Sendable, Identifiable {
        let id: String
        let label: String
        let subjectTag: String
        let includesBuilding: Bool
        let body: String
    }
}
