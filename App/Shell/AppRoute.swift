import Foundation

enum AppTab: Hashable {
    case home, browse, myReports
}

/// Every pushed screen (screen spec 0.3). Each stack registers one destination for this type.
enum AppRoute: Hashable {
    case building(id: String)
    case finding(buildingID: String, findingID: String)
    case ratings(section: RatingsSection?)
    case about
    case privacy
    /// `explainer(id: "all")` lists every explainer.
    case explainer(id: String)
    case resources
    case landlords(buildingID: String?)
    case reinspection(buildingID: String)
    case report(id: UUID)
    case letter(id: UUID)
    case cityRequest(details: IssueDetails)

    enum RatingsSection: Hashable {
        case value
    }

    static let allExplainersID = "all"

    /// Routes to the student's own items, removed when those items are deleted.
    var isMyItem: Bool {
        switch self {
        case .report, .letter, .cityRequest: true
        default: false
        }
    }
}

/// The root sheets. Only one is active at a time.
enum AppSheet: Identifiable, Hashable {
    case signIn
    case reportFlow(prefillBuildingID: String?)
    case compare
    case filters

    var id: Self { self }
}

/// The My Reports selection: a report or a letter.
enum MyItemID: Hashable {
    case report(UUID)
    case letter(UUID)
}

/// The action that asked for sign-in, performed right after "Continue with CalNet".
enum PendingAction: Equatable {
    case sendReport
}
