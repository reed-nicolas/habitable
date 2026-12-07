import Foundation
import Observation
import os

@MainActor
@Observable
final class AppModel {
    let catalog: Catalog
    let assessments: [BuildingAssessment]

    var selectedTab: AppTab = .home
    var homePath: [AppRoute] = []
    var browsePath: [AppRoute] = []
    var myReportsPath: [AppRoute] = []
    /// The Browse split view selection; on iPhone it pushes the building.
    var browseSelection: String?
    var myReportsSelection: MyItemID?

    var compareSelection: [String] = []
    var browseMode = BrowseMode.list
    var browseSearch = ""
    var neighborhoodFilter: Set<String> = []
    var sort: BuildingSort = .grade

    var activeSheet: AppSheet?
    var pendingAfterSignIn: PendingAction?

    private(set) var isSignedIn: Bool
    private(set) var favoriteIDs: [String]
    private(set) var reports: [Report]
    private(set) var letters: [Letter]
    @ObservationIgnored private var appliedRevision = 0

    #if DEBUG
    /// Where a DEBUG route opens the report flow; the flow clears it once read.
    var demoReportEntry: DemoReportEntry?
    #endif

    private let preferences: Preferences
    private let location: ReportsLocation
    private let store: ReportStore
    private let fixedToday: CalendarDate?
    private let assessmentsByID: [String: BuildingAssessment]

    init(catalog: Catalog, preferences: Preferences, location: ReportsLocation, fixedToday: CalendarDate? = nil) {
        self.catalog = catalog
        assessments = catalog.buildings.map { BuildingAssessment(building: $0, catalog: catalog) }
        assessmentsByID = Dictionary(uniqueKeysWithValues: assessments.map { ($0.id, $0) })
        self.preferences = preferences
        self.location = location
        self.fixedToday = fixedToday
        isSignedIn = preferences.isSignedIn
        favoriteIDs = preferences.favoriteIDs.filter { catalog.building($0) != nil }

        let index: ReportsFile?
        do {
            index = try location.load()
        } catch {
            Logger.app.error("Couldn't read the reports file: \(error)")
            index = nil
        }
        store = ReportStore(location: location, index: index)
        reports = index?.reports ?? []
        letters = index?.letters ?? []
        Task { [store] in try? await store.removeUnreferencedAttachments() }
    }

    /// Reports, letters and City requests use the device date; catalog rules use `snapshotDate`.
    var today: CalendarDate { fixedToday ?? CalendarDate(.now) }

    var letterComposer: LetterComposer { LetterComposer(catalog: catalog) }

    func assessment(for buildingID: String) -> BuildingAssessment? {
        assessmentsByID[buildingID]
    }

    // MARK: - Navigation

    func present(_ sheet: AppSheet) {
        activeSheet = sheet
    }

    func openBuilding(_ id: String) {
        selectedTab = .browse
        browseSelection = id
        browsePath = []
    }

    /// Browse with every building showing, so none of the favorites is hidden.
    func showAllBuildings() {
        selectedTab = .browse
        browseMode = .list
        browseSearch = ""
        neighborhoodFilter = []
        browseSelection = nil
        browsePath = []
    }

    func showAllMyItems() {
        selectedTab = .myReports
        myReportsSelection = nil
        myReportsPath = []
    }

    func openMyItem(_ item: MyItemID) {
        selectedTab = .myReports
        myReportsSelection = item
        myReportsPath = []
    }

    // MARK: - Sign-in and favorites

    func isFavorite(_ buildingID: String) -> Bool {
        favoriteIDs.contains(buildingID)
    }

    func toggleFavorite(_ buildingID: String) {
        let isAdding = !isFavorite(buildingID)
        favoriteIDs.removeAll { $0 == buildingID }
        if isAdding { favoriteIDs.insert(buildingID, at: 0) }
        preferences.favoriteIDs = favoriteIDs
    }

    /// Signs in and returns the pending action so the report flow can send.
    @discardableResult
    func signIn() -> PendingAction? {
        isSignedIn = true
        preferences.isSignedIn = true
        let pending = pendingAfterSignIn
        pendingAfterSignIn = nil
        return pending
    }

    func cancelSignIn() {
        pendingAfterSignIn = nil
    }

    func signOut() {
        isSignedIn = false
        preferences.isSignedIn = false
    }

    // MARK: - Reports and letters

    func report(_ id: UUID) -> Report? { reports.first { $0.id == id } }
    func letter(_ id: UUID) -> Letter? { letters.first { $0.id == id } }

    func photoURL(_ attachment: Attachment) -> URL { location.attachmentURL(attachment) }

    /// Saves a sent report and its new photo files, keyed by file name. On failure nothing changes, so the draft stays.
    func add(_ report: Report, attachmentData: [String: Data] = [:]) async throws {
        apply(try await store.update(addingAttachments: attachmentData) { $0.reports.append(report) })
    }

    func add(_ letter: Letter) async throws {
        apply(try await store.update { $0.letters.append(letter) })
    }

    /// Saves edits to an existing letter; if it was deleted meanwhile, it stays deleted.
    func update(_ letter: Letter) async throws {
        if let saved = try await store.replace(letter) { apply(saved) }
    }

    func deleteReport(_ id: UUID) async throws {
        apply(try await store.update { file in file.reports.removeAll { $0.id == id } })
        clearMyItemNavigation()
    }

    func deleteLetter(_ id: UUID) async throws {
        apply(try await store.update { file in file.letters.removeAll { $0.id == id } })
        clearMyItemNavigation()
    }

    private func apply(_ saved: ReportStore.Saved) {
        guard saved.revision > appliedRevision else { return }
        appliedRevision = saved.revision
        reports = saved.file.reports
        letters = saved.file.letters
    }

    private func clearMyItemNavigation() {
        myReportsSelection = nil
        homePath.removeAll(where: \.isMyItem)
        browsePath.removeAll(where: \.isMyItem)
        myReportsPath.removeAll(where: \.isMyItem)
    }
}

extension Logger {
    static let app = Logger(subsystem: "com.reednicolas.ph101sustainablehousing", category: "app")
}
