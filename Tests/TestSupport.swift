import Foundation
@testable import PH101SustainableHousing

/// The bundled catalog as raw JSON, for validation and for synthetic buildings.
enum TestCatalog {
    static let data: Data = {
        let url = Bundle.main.url(forResource: "catalog", withExtension: "json", subdirectory: "data")!
        return try! Data(contentsOf: url)
    }()

    static let text = String(decoding: data, as: UTF8.self)
    static let catalog = try! CatalogRepository.decode(data)

    static var json: [String: Any] {
        try! JSONSerialization.jsonObject(with: data) as! [String: Any]
    }

    static var rawBuildings: [[String: Any]] {
        json["buildings"] as! [[String: Any]]
    }

    /// Decodes the catalog after `change` edits its JSON.
    static func modified(_ change: (inout [String: Any]) -> Void) throws -> Catalog {
        var object = json
        change(&object)
        return try CatalogRepository.decode(JSONSerialization.data(withJSONObject: object))
    }

    /// Assesses Larkspur House after `change` edits its JSON.
    static func larkspur(_ change: (inout [String: Any]) -> Void) throws -> BuildingAssessment {
        let catalog = try modified { object in
            var buildings = object["buildings"] as! [[String: Any]]
            let index = buildings.firstIndex { $0["id"] as? String == "larkspur-house" }!
            change(&buildings[index])
            object["buildings"] = buildings
        }
        return BuildingAssessment(building: catalog.building("larkspur-house")!, catalog: catalog)
    }

    static func assessment(_ id: String) -> BuildingAssessment {
        BuildingAssessment(building: catalog.building(id)!, catalog: catalog)
    }
}

extension Dictionary where Key == String, Value == Any {
    /// Edits the inspection with `id` in a raw building.
    mutating func editInspection(_ id: String, _ change: (inout [String: Any]) -> Void) {
        var inspections = self["inspections"] as! [[String: Any]]
        let index = inspections.firstIndex { $0["id"] as? String == id }!
        change(&inspections[index])
        self["inspections"] = inspections
    }

    /// Edits the first finding of a raw inspection.
    mutating func editFirstFinding(_ change: (inout [String: Any]) -> Void) {
        var findings = self["findings"] as! [[String: Any]]
        change(&findings[0])
        self["findings"] = findings
    }

    func inspection(_ id: String) -> [String: Any] {
        (self["inspections"] as! [[String: Any]]).first { $0["id"] as? String == id }!
    }
}

extension PartialReason {
    var key: String {
        switch self {
        case .lowCoverage: "lowCoverage"
        case .missingCritical: "missingCritical"
        case .noCommonAreas: "noCommonAreas"
        case .stale: "stale"
        case .cityOnly: "cityOnly"
        }
    }
}

extension InspectionResult {
    /// The `historyStates` form: "graded:B:85", "partial", "city:1", "ownerChecklist".
    var key: String {
        switch self {
        case .graded(let grade, let score): "graded:\(grade.rawValue):\(score)"
        case .partial: "partial"
        case .city(let count): "city:\(count)"
        case .ownerChecklist: "ownerChecklist"
        }
    }
}

func temporaryDirectory() -> URL {
    URL.temporaryDirectory.appending(path: "tests-\(UUID().uuidString)", directoryHint: .isDirectory)
}
