import SwiftUI
import os

@main
struct HabitableApp: App {
    @State private var model: AppModel?

    init() {
        Nunito.styleNavigationBars()
        _model = State(initialValue: Self.makeModel())
    }

    var body: some Scene {
        WindowGroup {
            if let model {
                RootView()
                    .environment(model)
            } else {
                ContentUnavailableView(
                    "Data didn't load",
                    systemImage: "exclamationmark.triangle",
                    description: Text("The building catalog couldn't be read. Reinstall the app.")
                )
            }
        }
    }

    private static func makeModel() -> AppModel? {
        let catalog: Catalog
        do {
            catalog = try CatalogRepository.loadBundled()
        } catch {
            Logger.app.fault("Catalog failed to load: \(error)")
            return nil
        }
        #if DEBUG
        return DemoLaunch(arguments: ProcessInfo.processInfo.arguments).makeModel(catalog: catalog)
        #else
        return AppModel(catalog: catalog, preferences: Preferences(defaults: .standard), location: .applicationSupport)
        #endif
    }
}
