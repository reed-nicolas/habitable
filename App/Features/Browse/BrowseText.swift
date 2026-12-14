import Foundation

/// Display copy Browse derives from the catalog (data spec 4, 5.2, 7.10, 7.13 and screen spec S4 to S7).
extension RentControl {
    /// Compare and filter label.
    var name: String {
        switch self {
        case .fullyCovered: "Fully covered"
        case .partiallyCovered: "Partially covered"
        case .notCovered: "Not covered"
        case .unknownOrMixed: "Unknown or mixed"
        }
    }

    /// The building line after its short name.
    var explanation: String {
        switch self {
        case .fullyCovered:
            "A local rent ceiling and just-cause eviction protections apply. The Rent Board's lookup shows each unit's recorded ceiling, which can be out of date."
        case .partiallyCovered:
            "Local just-cause eviction protections apply, but Berkeley sets no rent ceiling. State rent limits may apply."
        case .notCovered:
            "State rules may still apply."
        case .unknownOrMixed:
            "Coverage can differ by unit."
        }
    }

    /// "Not covered" reads "Not covered by Berkeley rent control" on the building page.
    var buildingName: String {
        self == .notCovered ? "Not covered by Berkeley rent control" : name
    }
}

extension CategoryID {
    var symbol: String {
        switch self {
        case .safety: "checkmark.shield"
        case .moldMoisture: "humidity"
        case .pests: "ant"
        case .energyHeating: "heater.vertical"
        case .smokeHeatReadiness: "aqi.medium"
        case .waterEfficiency: "drop"
        }
    }
}

extension Finding {
    /// Short status for lists: "Open", "Corrected Oct 30, 2026 · verified", "Owner reports fixed".
    var shortStatus: String {
        switch status {
        case .open: severity == .readiness ? "Readiness gap" : "Open"
        case .correctedVerified: "Corrected \(correctedOn.map(DisplayFormat.day) ?? "") · verified"
        case .ownerReportsFixed: "Owner reports fixed"
        }
    }

    /// Data spec 4, FindingStatus.
    var fullStatus: String {
        let day = correctedOn.map(DisplayFormat.day) ?? ""
        switch status {
        case .open: return "Open"
        case .correctedVerified:
            return "Corrected \(day) · verified \(verifiedBy == .cityReinspection ? "at a City follow-up visit" : "by a Commission inspector")"
        case .ownerReportsFixed: return "Owner reports fixed \(day) · not yet verified"
        }
    }

    /// "Open · Unit 5"
    var statusAndLocation: String {
        "\(status == .ownerReportsFixed ? "Owner reports fixed" : status == .open ? "Open" : "Corrected") · \(location)"
    }

    var statusSymbol: String {
        switch status {
        case .open: severity == .readiness ? "info.circle" : "exclamationmark.circle.fill"
        case .correctedVerified: "checkmark.circle.fill"
        case .ownerReportsFixed: "clock"
        }
    }

    /// "Cited under Health and Safety Code § 17920.3(a)(6)"
    var codeLine: String? {
        codeRef.map { ref in
            (ref.relation == .cited ? "Cited under " : "May relate to ") + "\(ref.law) § \(ref.section)"
        }
    }
}

extension Inspection {
    /// The kind inside a sentence: "owner-requested Housing Commission inspection", "City complaint inspection".
    var kindInSentence: String {
        basis == .voluntary ? "owner-requested Housing Commission inspection" : basis.kindName
    }

    /// "City complaint inspection, Nov 2026"
    var groupTitle: String {
        "\(basis.kindName), \(DisplayFormat.month(inspectedOn.yearMonth))"
    }
}

extension HistoryEntry {
    /// "Heating · Nov 2026"
    var title: String { "\(category.displayName) · \(DisplayFormat.month(month))" }

    var statusText: String {
        switch (status, resolution) {
        case (.open, _): "Open"
        case (.resolved, .cityVerifiedFix): "Resolved · City verified the fix"
        case (.resolved, _): "Resolved · tenant confirmed"
        }
    }

    var verificationText: String {
        verification == .cityVerified ? "City-verified" : "Tenant-reported"
    }
}

extension BuildingAssessment {
    /// "Haste St, Southside"
    var streetLine: String { "\(building.street), \(neighborhood.name)" }

    /// Data spec 5.2 for one category, or "Not inspected".
    func categoryValue(_ category: GradingCategory, grading: Grading) -> (text: String, accessibility: String, fraction: Double?) {
        guard let basis else { return ("Not inspected", "Not inspected", nil) }
        guard let score = GradeCalculator(grading: grading).categoryScore(category, in: basis) else {
            return ("Not applicable", "Not applicable", nil)
        }
        if state == .graded {
            let points = DisplayFormat.points(score.points)
            return ("\(points)/\(category.weight)", "\(points) out of \(category.weight)", score.points / Double(category.weight))
        }
        let text = score.assessed == 0 ? "Not assessed" : "\(score.assessed) of \(score.applicable) checks assessed"
        return (text, text, nil)
    }

    /// Compare's Grade cell: "B · 85/100".
    var compareGrade: String {
        guard let grade, let displayedScore else { return stateText }
        return "\(grade.rawValue) · \(displayedScore)/100"
    }

    /// Compare's Value cell: the label word, then the comparison without repeated words.
    var compareValue: (label: String, detail: String) {
        switch value {
        case .great, .good, .fair, .poor:
            let label = String(value.text.dropLast(" value".count))
            guard let comparison = rentComparison else { return (label, "") }
            let detail = comparison.percent == 0
                ? "about the same as \(comparison.neighborhoodName) rents"
                : "\(comparison.percent)% \(comparison.difference < 0 ? "below" : "above") \(comparison.neighborhoodName) rents"
            return (label, detail)
        case .rentOnly:
            return ("Unavailable", "not yet inspected")
        default:
            return ("Unavailable", value.text.components(separatedBy: " · ").last ?? "")
        }
    }

    /// "Built in the 1920s"
    var builtLine: String { "Built in the \(building.yearBuilt / 10 * 10)s" }

    /// "2-bedroom and 1-bedroom units"
    var unitTypesLine: String {
        let types = building.unitRents.map(\.unitType)
        let bedrooms = types.compactMap { type -> String? in
            switch type {
            case .studio: nil
            case .oneBed: "1-bedroom"
            case .twoBed: "2-bedroom"
            case .threeBedPlus: "3+ bedroom"
            }
        }
        var parts = bedrooms.isEmpty ? [] : [serialList(bedrooms) + " units"]
        if let studioIndex = types.firstIndex(of: .studio) {
            parts.insert("studios", at: studioIndex == 0 ? 0 : parts.count)
        }
        let line = serialList(parts)
        return line.prefix(1).uppercased() + line.dropFirst()
    }
}

/// "Larkspur House and Quince Court", "Larkspur House, Quince Court, and Wren Court"
func serialList(_ names: [String]) -> String {
    switch names.count {
    case 0, 1: names.first ?? ""
    case 2: "\(names[0]) and \(names[1])"
    default: names.dropLast().joined(separator: ", ") + ", and " + names.last!
    }
}
