import Foundation
import Testing
@testable import PH101SustainableHousing

struct ContactMailTests {
    private let contact = TestCatalog.catalog.contact

    private func query(_ url: URL?) -> [String: String] {
        let items = URLComponents(url: url!, resolvingAgainstBaseURL: false)!.queryItems!
        return Dictionary(uniqueKeysWithValues: items.map { ($0.name, $0.value ?? "") })
    }

    @Test func inspectionRequestNamesTheBuilding() {
        let url = contact.mailURL(for: "inspectionRequest", building: TestCatalog.catalog.building("larkspur-house"))
        #expect(url?.scheme == "mailto")
        #expect(url?.absoluteString.hasPrefix("mailto:contact@habitable.example?") == true)
        let fields = query(url)
        #expect(fields["subject"] == "[Inspection request] Larkspur House")
        #expect(fields["body"]?.hasPrefix("Building: Larkspur House, Haste St\n") == true)
    }

    @Test func withoutABuildingTheSubjectIsTheTagAndTheBodyIsBlank() {
        let fields = query(contact.mailURL(for: "inspectionRequest"))
        #expect(fields["subject"] == "[Inspection request]")
        #expect(fields["body"]?.hasPrefix("Building: \n") == true)
        #expect(fields["body"]?.contains("{building}") == false)
    }

    @Test func questionsNeverIncludeTheBuilding() {
        let fields = query(contact.mailURL(for: "question", building: TestCatalog.catalog.building("larkspur-house")))
        #expect(fields["subject"] == "[Question]")
    }
}

struct HomeItemsTests {
    @Test func reportsAndLettersAreNewestFirst() {
        func report(day: Int) -> Report {
            Report(id: UUID(), reportedAt: CalendarDate(year: 2026, month: 12, day: day).date,
                   details: DemoLaunch.fixtureDetails, attachments: [])
        }
        let older = report(day: 1)
        let newer = report(day: 5)
        let written = CalendarDate(year: 2026, month: 12, day: 3)
        let letter = LetterComposer(catalog: TestCatalog.catalog)
            .makeLetter(from: DemoLaunch.fixtureDetails, reportId: nil, now: written.date, today: written)
        let items = MyItem.newestFirst(reports: [older, newer], letters: [letter])
        #expect(items.map(\.id) == [.report(newer.id), .letter(letter.id), .report(older.id)])
    }
}
