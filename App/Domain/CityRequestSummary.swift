import Foundation

/// Data spec 9.5: the City inspection request summary, one fact per line.
enum CityRequestSummary {
    static func text(for details: IssueDetails, catalog: Catalog) -> String {
        let landlordTold = switch (details.priorContact.kind, details.priorContact.date) {
        case (.verbal, let date?): "\(DisplayFormat.longDay(date)), in person or by phone"
        case (.written, let date?): "\(DisplayFormat.longDay(date)), in writing"
        default: "Not yet"
        }
        return [
            "Address: \(catalog.withUnit(catalog.placeLine(details.building), details.unit)), Berkeley, CA",
            "Problem: \(catalog.problem(details.problemId)?.title ?? "")",
            "Noticed: \(DisplayFormat.longDay(details.startedOn))",
            "Landlord told: \(landlordTold)",
        ].joined(separator: "\n")
    }
}

extension Catalog {
    /// "Larkspur House, Haste St", or the street the student typed.
    func placeLine(_ building: BuildingReference) -> String {
        switch building {
        case .catalog(let id): self.building(id).map { "\($0.name), \($0.street)" } ?? ""
        case .manual(let street): street
        }
    }

    /// "Larkspur House, Unit 3": the building name, or the street the student typed, and the unit.
    func buildingAndUnit(_ details: IssueDetails) -> String {
        let name = switch details.building {
        case .catalog(let id): building(id)?.name ?? ""
        case .manual(let street): street
        }
        return withUnit(name, details.unit)
    }

    fileprivate func withUnit(_ place: String, _ unit: String?) -> String {
        guard let unit = unit?.trimmingCharacters(in: .whitespaces), !unit.isEmpty else { return place }
        return "\(place), Unit \(unit)"
    }
}
