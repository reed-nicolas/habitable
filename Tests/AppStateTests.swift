import Foundation
import Testing
@testable import PH101SustainableHousing

struct ReportStoreTests {
    private func sampleFile() -> ReportsFile {
        let report = Report(id: UUID(), reportedAt: Date(timeIntervalSince1970: 1_796_000_000),
                            details: DemoLaunch.fixtureDetails, attachments: [])
        return ReportsFile(reports: [report], letters: [])
    }

    @Test func roundTripsAndExcludesFromBackup() throws {
        let location = ReportsLocation(directory: temporaryDirectory())
        #expect(try location.load() == ReportsFile())

        let file = sampleFile()
        try location.save(file)
        #expect(try location.load() == file)
        #expect(try location.directory.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true)

        let json = try JSONSerialization.jsonObject(with: Data(contentsOf: location.fileURL)) as! [String: Any]
        let report = (json["reports"] as! [[String: Any]])[0]
        let details = report["details"] as! [String: Any]
        #expect(json["schemaVersion"] as? Int == 2)
        #expect(details["building"] as? [String: String] == ["kind": "catalog", "buildingId": "larkspur-house"])
        #expect(details["startedOn"] as? String == "2026-11-30")
        #expect(details["priorContact"] as? [String: String] == ["kind": "verbal", "date": "2026-12-01"])
    }

    @Test func removesUnreferencedAttachmentsAndDeletesAll() throws {
        let location = ReportsLocation(directory: temporaryDirectory())
        try FileManager.default.createDirectory(at: location.attachmentsURL, withIntermediateDirectories: true)
        let kept = Attachment(id: UUID(), fileName: "kept.jpg", addedAt: .now, pixelWidth: 10, pixelHeight: 10)
        for name in ["kept.jpg", "orphan.jpg"] {
            try Data([0]).write(to: location.attachmentsURL.appending(path: name))
        }
        let report = Report(id: UUID(), reportedAt: .now, details: DemoLaunch.fixtureDetails, attachments: [kept])
        let file = ReportsFile(reports: [report], letters: [])
        try location.save(file)

        try location.removeUnreferencedAttachments(in: file)
        #expect(try FileManager.default.contentsOfDirectory(atPath: location.attachmentsURL.path) == ["kept.jpg"])

        try location.deleteAll()
        #expect(!FileManager.default.fileExists(atPath: location.fileURL.path))
        #expect(!FileManager.default.fileExists(atPath: location.attachmentsURL.path))
    }
}

@MainActor
struct AppModelTests {
    let directory = temporaryDirectory()
    let defaults = UserDefaults(suiteName: "tests.\(UUID().uuidString)")!

    private func makeModel() -> AppModel {
        AppModel(catalog: TestCatalog.catalog, preferences: Preferences(defaults: defaults),
                 location: ReportsLocation(directory: directory), fixedToday: CalendarDate(year: 2026, month: 12, day: 5))
    }

    @Test func favoritesNeedNoSignIn() {
        let model = makeModel()
        model.toggleFavorite("larkspur-house")
        #expect(!model.isSignedIn)
        #expect(model.activeSheet == nil)
        #expect(model.isFavorite("larkspur-house"))

        model.toggleFavorite("quince-court")
        #expect(model.favoriteIDs == ["quince-court", "larkspur-house"])
        #expect(makeModel().favoriteIDs == ["quince-court", "larkspur-house"])

        model.toggleFavorite("larkspur-house")
        #expect(model.favoriteIDs == ["quince-court"])
    }

    @Test func savesReportsAndLetters() async throws {
        let model = makeModel()
        // The file stores whole seconds (ISO 8601).
        let now = Date(timeIntervalSince1970: 1_796_000_000)
        let report = Report(id: UUID(), reportedAt: now, details: DemoLaunch.fixtureDetails, attachments: [])
        try await model.add(report)
        var letter = model.letterComposer.makeLetter(from: report.details, reportId: report.id, now: now, today: model.today)
        try await model.add(letter)
        letter.tenantName = "Jordan Lee"
        try await model.update(letter)

        let reloaded = makeModel()
        #expect(reloaded.reports == [report])
        #expect(reloaded.letters == [letter])
    }

    @Test func overlappingSendAndLetterSaveBothPersist() async throws {
        let model = makeModel()
        let report = Report(id: UUID(), reportedAt: Date(timeIntervalSince1970: 1_796_000_000),
                            details: DemoLaunch.fixtureDetails, attachments: [])
        let letter = model.letterComposer.makeLetter(from: report.details, reportId: nil, now: report.reportedAt, today: model.today)

        async let sent: Void = model.add(report)
        async let saved: Void = model.add(letter)
        _ = try await (sent, saved)

        #expect(model.reports == [report] && model.letters == [letter])
        let reloaded = makeModel()
        #expect(reloaded.reports == [report])
        #expect(reloaded.letters == [letter])
    }

    @Test func updateDoesNotRestoreADeletedLetter() async throws {
        let model = makeModel()
        var letter = model.letterComposer.makeLetter(from: DemoLaunch.fixtureDetails, reportId: nil, now: .now, today: model.today)
        try await model.add(letter)
        try await model.deleteLetter(letter.id)
        letter.tenantName = "Jordan Lee"
        try await model.update(letter)

        #expect(model.letters.isEmpty)
        #expect(makeModel().letters.isEmpty)
    }

    @Test func unreadableIndexKeepsAttachments() async throws {
        let location = ReportsLocation(directory: directory)
        try FileManager.default.createDirectory(at: location.attachmentsURL, withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: location.fileURL)
        try Data([0]).write(to: location.attachmentsURL.appending(path: "photo.jpg"))

        let model = makeModel()
        #expect(model.reports.isEmpty)
        let store = ReportStore(location: location, index: nil)
        try await store.removeUnreferencedAttachments()
        #expect(try FileManager.default.contentsOfDirectory(atPath: location.attachmentsURL.path) == ["photo.jpg"])
        await #expect(throws: (any Error).self) { try await model.add(model.letterComposer.makeLetter(
            from: DemoLaunch.fixtureDetails, reportId: nil, now: .now, today: model.today)) }
        #expect(try Data(contentsOf: location.fileURL) == Data("not json".utf8))
    }

    @Test func deletingClearsMyItemRoutes() async throws {
        let model = makeModel()
        let report = Report(id: UUID(), reportedAt: .now, details: DemoLaunch.fixtureDetails, attachments: [])
        try await model.add(report)
        model.openMyItem(.report(report.id))
        model.myReportsPath = [.cityRequest(details: report.details)]
        model.homePath = [.about, .report(id: report.id)]

        try await model.deleteReport(report.id)
        #expect(model.reports.isEmpty)
        #expect(model.myReportsSelection == nil)
        #expect(model.myReportsPath.isEmpty)
        #expect(model.homePath == [.about])
        #expect(makeModel().reports.isEmpty)
    }
}
