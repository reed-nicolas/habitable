import Foundation
import Testing
@testable import PH101SustainableHousing

struct CityRequestSummaryTests {
    @Test func larkspurFixture() {
        var details = DemoLaunch.fixtureDetails
        details.unit = "3"
        #expect(CityRequestSummary.text(for: details, streetNumber: " 2420 ", catalog: TestCatalog.catalog) == """
        Address: 2420 Haste St (Larkspur House), Unit 3, Berkeley, CA
        Problem: No heat
        Details: The wall heater stopped working Sunday night. The bedroom is 58°F in the morning.
        Noticed: November 30, 2026
        Landlord told: December 1, 2026, in person or by phone
        """)
        #expect(CityRequestSummary.text(for: details, catalog: TestCatalog.catalog).hasPrefix("Address: [Street number] Haste St (Larkspur House), Unit 3"))
    }

    @Test func manualAddressWithoutUnitOrContact() {
        var details = DemoLaunch.fixtureDetails
        details.building = .manual(street: "2400 Example St")
        details.unit = nil
        details.priorContact = PriorContact(kind: .none)
        let lines = CityRequestSummary.text(for: details, catalog: TestCatalog.catalog).split(separator: "\n")
        #expect(lines.first == "Address: 2400 Example St, Berkeley, CA")
        #expect(lines.last == "Landlord told: Not yet")

        details.priorContact = PriorContact(kind: .written, date: CalendarDate(year: 2026, month: 12, day: 1))
        #expect(CityRequestSummary.text(for: details, catalog: TestCatalog.catalog).hasSuffix("Landlord told: December 1, 2026, in writing"))
    }
}

@MainActor
struct ReportDraftTests {
    let today = CalendarDate(year: 2026, month: 12, day: 5)

    @Test func needsABuildingAndADescription() {
        let draft = ReportDraft(building: nil)
        draft.problemID = "noHeat"
        draft.description = "  "
        #expect(draft.details(catalog: TestCatalog.catalog, today: today) == nil)
        draft.building = .manual(street: "2400 Example St")
        #expect(draft.details(catalog: TestCatalog.catalog, today: today) == nil)
        draft.description = " No heat since Sunday. "
        #expect(draft.details(catalog: TestCatalog.catalog, today: today)?.description == "No heat since Sunday.")
    }

    @Test func copiesTheProblemAndDefaultsDatesToToday() throws {
        let draft = ReportDraft(building: .catalog(buildingId: "larkspur-house"))
        draft.problemID = "gasSmell"
        draft.description = "Gas smell in the kitchen."
        draft.unit = " "
        draft.priorContactKind = .verbal
        let details = try #require(draft.details(catalog: TestCatalog.catalog, today: today))
        #expect(details.issueCategory == .gasElectrical)
        #expect(details.urgencyTier == .emergency)
        #expect(details.unit == nil)
        #expect(details.startedOn == today)
        #expect(details.priorContact == PriorContact(kind: .verbal, date: today))

        draft.priorContactDate = CalendarDate(year: 2026, month: 12, day: 1)
        draft.priorContactKind = .none
        #expect(draft.details(catalog: TestCatalog.catalog, today: today)?.priorContact == PriorContact(kind: .none))
    }

    @Test func choosingAProblemAloneIsNotAChange() {
        let draft = ReportDraft(building: .catalog(buildingId: "larkspur-house"))
        draft.problemID = "noHeat"
        #expect(!draft.hasChanges)
        draft.unit = "3"
        #expect(draft.hasChanges)

        let picked = ReportDraft(building: nil)
        picked.building = .catalog(buildingId: "quince-court")
        #expect(picked.hasChanges)
    }
}

@MainActor
struct ReportFlowTests {
    let directory = temporaryDirectory()

    private func makeModel() -> AppModel {
        AppModel(catalog: TestCatalog.catalog, preferences: Preferences(defaults: UserDefaults(suiteName: "tests.\(UUID().uuidString)")!),
                 location: ReportsLocation(directory: directory), fixedToday: CalendarDate(year: 2026, month: 12, day: 5))
    }

    private func filledFlow() -> ReportFlow {
        let flow = ReportFlow(prefillBuildingID: "larkspur-house")
        flow.draft.problemID = "noHeat"
        flow.draft.unit = "3"
        flow.draft.description = "The wall heater stopped working Sunday night."
        return flow
    }

    @Test func aDifferentProblemClearsItsDetailsButKeepsThePlace() {
        let flow = filledFlow()
        flow.draft.startedOn = CalendarDate(year: 2026, month: 12, day: 1)
        flow.draft.priorContactKind = .written
        flow.selectProblem("noHeat")
        #expect(flow.draft.description == "The wall heater stopped working Sunday night.")
        #expect(flow.draft.priorContactKind == .written)

        flow.selectProblem("moldDamp")
        #expect(flow.draft.problemID == "moldDamp")
        #expect(flow.draft.building == .catalog(buildingId: "larkspur-house"))
        #expect(flow.draft.unit == "3")
        #expect(flow.draft.description.isEmpty)
        #expect(flow.draft.startedOn == nil)
        #expect(flow.draft.priorContactKind == .none)
        #expect(flow.draft.photos.isEmpty)
    }

    @Test func sendSavesTheReportAndShowsWhatHappensNext() async throws {
        let model = makeModel()
        let flow = filledFlow()
        flow.path.append(ReportFlow.Step.guidance(problemID: "noHeat"))

        #expect(await flow.send(using: model))
        let report = try #require(model.reports.first)
        #expect(flow.sentReportID == report.id)
        #expect(flow.path.isEmpty)
        #expect(report.details.building == .catalog(buildingId: "larkspur-house"))
        #expect(CalendarDate(report.reportedAt) == model.today)
        #expect(makeModel().reports == [report])
    }

    @Test func aLetterFromTheDraftFollowsItAndJoinsTheSentReport() async throws {
        let model = makeModel()
        let flow = filledFlow()

        await flow.writeLetter(using: model)
        let letterID = try #require(flow.draft.letterID)
        #expect(model.letters.count == 1)
        #expect(model.letter(letterID)?.text.contains("Larkspur House") == true)

        flow.draft.description = "The heater is still off."
        await flow.writeLetter(using: model)
        #expect(model.letters.count == 1)
        #expect(model.letter(letterID)?.text.contains("The heater is still off.") == true)

        await flow.send(using: model)
        #expect(model.letter(letterID)?.reportId == flow.sentReportID)
    }

    @Test func aFailedSendKeepsTheDraft() async throws {
        let model = makeModel()
        let flow = filledFlow()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: directory.path)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: directory.path) }

        #expect(await !flow.send(using: model))
        #expect(flow.isShowingSendError)
        #expect(flow.sentReportID == nil)
        #expect(flow.draft.description == "The wall heater stopped working Sunday night.")
        #expect(model.reports.isEmpty)
    }
}
