import Foundation

/// Data spec 7.6. Reports, City findings and reinspection requests never change the order.
enum BuildingSort: String, CaseIterable, Identifiable, Sendable {
    case grade, rent, recentlyInspected, name

    var id: Self { self }

    var title: String {
        switch self {
        case .grade: "Grade"
        case .rent: "Rent per bedroom"
        case .recentlyInspected: "Recently inspected"
        case .name: "Name"
        }
    }

    func sorted(_ items: [BuildingAssessment]) -> [BuildingAssessment] {
        items.sorted { lhs, rhs in
            let (left, right) = (key(lhs), key(rhs))
            if left != right { return left.lexicographicallyPrecedes(right) }
            return lhs.building.name.localizedStandardCompare(rhs.building.name) == .orderedAscending
        }
    }

    /// Smaller keys sort first; equal keys fall back to the name.
    private func key(_ item: BuildingAssessment) -> [Double] {
        switch self {
        case .grade:
            switch item.state {
            case .graded: [0, Double(Grade.allCases.firstIndex(of: item.grade!)!), -(item.evaluation?.score ?? 0)]
            case .partial: [1]
            case .notInspected: [2]
            }
        case .rent:
            item.primaryRent?.rentPerBedroom.map { [0, Double($0)] } ?? [1]
        case .recentlyInspected:
            item.basis.map { [0, -Double($0.inspectedOn.year * 10_000 + $0.inspectedOn.month * 100 + $0.inspectedOn.day)] } ?? [1]
        case .name:
            []
        }
    }
}
