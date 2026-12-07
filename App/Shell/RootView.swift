import SwiftUI

/// S0: three tabs and the root sheets.
struct RootView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        TabView(selection: $model.selectedTab) {
            Tab("Home", systemImage: "house", value: AppTab.home) {
                NavigationStack(path: $model.homePath) {
                    HomeView()
                        .appRouteDestinations()
                }
            }
            .accessibilityIdentifier("tab.home")

            Tab("Browse", systemImage: "building.2", value: AppTab.browse) {
                BrowseView()
            }
            .accessibilityIdentifier("tab.browse")

            Tab("My Reports", systemImage: "doc.text", value: AppTab.myReports) {
                MyReportsView()
            }
            .accessibilityIdentifier("tab.myReports")
        }
        .tabViewStyle(.sidebarAdaptable)
        .tint(.accent)
        .sheet(item: $model.activeSheet) { sheet in
            SheetContent(sheet: sheet)
        }
    }
}

private struct SheetContent: View {
    let sheet: AppSheet

    var body: some View {
        switch sheet {
        case .signIn: SignInView()
        case .reportFlow(let buildingID): ReportFlowView(prefillBuildingID: buildingID)
        case .compare: CompareView()
        case .filters: FilterView()
        }
    }
}
