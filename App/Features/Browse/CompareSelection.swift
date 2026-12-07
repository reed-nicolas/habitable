import SwiftUI

/// Screen spec S3 and S4: up to three buildings, in selection order, announced to VoiceOver.
extension AppModel {
    static let maxCompare = 3

    func isComparing(_ buildingID: String) -> Bool {
        compareSelection.contains(buildingID)
    }

    /// True when the toggle for this building can't add it.
    func compareIsFull(excluding buildingID: String) -> Bool {
        !isComparing(buildingID) && compareSelection.count >= Self.maxCompare
    }

    func toggleCompare(_ buildingID: String) {
        guard let name = catalog.building(buildingID)?.name else { return }
        let announcement: String
        if isComparing(buildingID) {
            compareSelection.removeAll { $0 == buildingID }
            announcement = "Removed \(name) from compare. \(compareSelection.count) selected."
        } else {
            guard compareSelection.count < Self.maxCompare else { return }
            compareSelection.append(buildingID)
            announcement = "Added \(name) to compare. \(compareSelection.count) selected."
        }
        AccessibilityNotification.Announcement(announcement).post()
    }

    /// Filtered by neighborhood and search, then sorted (data spec 7.6).
    func browseResults(search: String) -> [BuildingAssessment] {
        sort.sorted(searchMatches(search).filter {
            neighborhoodFilter.isEmpty || neighborhoodFilter.contains($0.building.neighborhoodId)
        })
    }

    /// Buildings whose name, street or neighborhood matches, before any filter.
    func searchMatches(_ search: String) -> [BuildingAssessment] {
        let query = search.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return assessments }
        return assessments.filter { item in
            [item.building.name, item.building.street, item.neighborhood.name]
                .contains { $0.localizedCaseInsensitiveContains(query) }
        }
    }
}
