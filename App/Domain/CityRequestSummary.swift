import Foundation

/// Data spec 9.5: the City inspection request summary, one fact per line.
enum CityRequestSummary {
    /// Catalog streets have no number, so the student's street number goes in front of the street.
    static func text(for details: IssueDetails, streetNumber: String = "", catalog: Catalog) -> String {
        let landlordTold = switch (details.priorContact.kind, details.priorContact.date) {
        case (.verbal, let date?): "\(DisplayFormat.longDay(date)), in person or by phone"
        case (.written, let date?): "\(DisplayFormat.longDay(date)), in writing"
        default: "Not yet"
        }
        let number = streetNumber.trimmingCharacters(in: .whitespaces)
        let place = switch details.building {
        case .catalog(let id): catalog.building(id).map { "\(number.isEmpty ? "[Street number]" : number) \($0.street) (\($0.name))" } ?? ""
        case .manual(let street): street
        }
        return [
            "Address: \(catalog.withUnit(place, details.unit)), Berkeley, CA",
            "Problem: \(catalog.problem(details.problemId)?.title ?? "")",
            "Details: \(details.description)",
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
