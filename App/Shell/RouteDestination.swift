import SwiftUI

extension View {
    /// Registers the one `AppRoute` destination for a navigation stack.
    func appRouteDestinations() -> some View {
        navigationDestination(for: AppRoute.self) { route in
            RouteDestination(route: route)
        }
    }
}

private struct RouteDestination: View {
    let route: AppRoute

    var body: some View {
        switch route {
        case .building(let id): BuildingView(buildingID: id)
        case .finding(let buildingID, let findingID): FindingView(buildingID: buildingID, findingID: findingID)
        case .ratings(let section): HowItWorksView(scrollTarget: section == .value ? .value : nil)
        case .about: AboutView()
        case .privacy: PrivacyView()
        case .explainer(let id): ExplainerView(explainerID: id)
        case .resources: ResourcesView()
        case .landlords(let buildingID): LandlordsView(buildingID: buildingID)
        case .reinspection(let buildingID): ReinspectionView(buildingID: buildingID)
        case .report(let id): ReportDetailView(reportID: id)
        case .letter(let id): LetterView(letterID: id)
        case .cityRequest(let reportID): CityRequestView(reportID: reportID)
        }
    }
}
