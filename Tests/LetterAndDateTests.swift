import Foundation
import Testing
@testable import PH101SustainableHousing

struct LetterComposerTests {
    let composer = LetterComposer(catalog: TestCatalog.catalog)
    let today = CalendarDate(year: 2026, month: 12, day: 5)

    private func makeLetter() -> Letter {
        var details = DemoLaunch.fixtureDetails
        details.unit = "3"
        return composer.makeLetter(from: details, reportId: nil, now: today.date, today: today)
    }

    @Test func defaults() {
        let letter = makeLetter()
        #expect(letter.recipientName == "Property manager")
        #expect(letter.tenantAddress == "Haste St, Unit 3")
        #expect(letter.subject == "Repair request for Haste St, Unit 3")
        #expect(!letter.respondByEnabled)
        #expect(letter.respondBy == CalendarDate(year: 2026, month: 12, day: 12))
        #expect(composer.defaultRespondBy(tier: .routine, today: today) == CalendarDate(year: 2026, month: 12, day: 19))
        #expect(composer.defaultRespondBy(tier: .emergency, today: today) == today)
    }

    @Test func generatedText() {
        var letter = makeLetter()
        letter.tenantAddress = "2420 Haste St, Unit 3"
        letter.respondByEnabled = true
        letter.refreshSuggestedText(using: composer)
        #expect(letter.text == """
        December 5, 2026

        Dear Property manager,

        I'm writing to request a repair in my unit at Larkspur House. The heating in my home isn't working. I noticed the problem on November 30, 2026.

        The wall heater stopped working Sunday night. The bedroom is 58°F in the morning.

        I contacted you about it in person or by phone on December 1, 2026.

        Please inspect and address this promptly.

        This may relate to California Civil Code section 1941.1, which lists working heating among the basic requirements for a rental home.

        Please confirm receipt and let me know when you can inspect and repair this issue. Please contact me to arrange a time to enter.

        I'd appreciate a reply by December 12, 2026.

        Thank you,
        [Your name]
        2420 Haste St, Unit 3
        Berkeley, CA
        """)
        #expect(letter.subject == "Repair request for 2420 Haste St, Unit 3")
    }

    @Test func replyByMovesOnlyWhenTheStudentChangesIt() {
        var letter = makeLetter()
        letter.setRespondByEnabled(true, today: today, using: composer)
        #expect(letter.respondBy == CalendarDate(year: 2026, month: 12, day: 12))

        // Reopened after the date passed, the letter keeps it; turning it off and on again moves it.
        let later = CalendarDate(year: 2026, month: 12, day: 20)
        letter.setRespondByEnabled(false, today: later, using: composer)
        #expect(letter.respondBy == CalendarDate(year: 2026, month: 12, day: 12))
        letter.setRespondByEnabled(true, today: later, using: composer)
        #expect(letter.respondBy == CalendarDate(year: 2026, month: 12, day: 27))
        #expect(letter.text.contains("I'd appreciate a reply by December 27, 2026."))

        letter.setRespondBy(CalendarDate(year: 2026, month: 12, day: 30), today: later, using: composer)
        #expect(letter.respondBy == CalendarDate(year: 2026, month: 12, day: 30))
        letter.setRespondBy(CalendarDate(year: 2026, month: 12, day: 18), today: later, using: composer)
        #expect(letter.respondBy == later)
    }

    @Test func manualAddressUsesHome() {
        var details = DemoLaunch.fixtureDetails
        details.building = .manual(street: "2400 Example St")
        details.unit = nil
        let letter = composer.makeLetter(from: details, reportId: nil, now: today.date, today: today)
        #expect(letter.tenantAddress == "2400 Example St")
        #expect(letter.text.contains("I'm writing to request a repair in my home."))
    }

    @Test func followsDetailsUntilEdited() {
        var letter = makeLetter()
        letter.tenantName = "Jordan Lee"
        letter.refreshSuggestedText(using: composer)
        #expect(letter.text.contains("Jordan Lee"))

        letter.text += "\nP.S. Thanks."
        letter.textEdited = true
        letter.tenantName = "Sam Lee"
        letter.refreshSuggestedText(using: composer)
        #expect(letter.text.contains("Jordan Lee"))
        #expect(letter.text.hasSuffix("P.S. Thanks."))

        letter.resetToSuggestedText(using: composer)
        #expect(!letter.textEdited)
        #expect(letter.text.contains("Sam Lee"))
        #expect(!letter.text.contains("P.S."))
    }
}

struct CalendarDateTests {
    @Test func parsing() {
        #expect(CalendarDate("2026-12-05") == CalendarDate(year: 2026, month: 12, day: 5))
        #expect(CalendarDate("2026-02-30") == nil)
        #expect(CalendarDate("2026-1-05") == nil)
        #expect(YearMonth("2026-08") == YearMonth(year: 2026, month: 8))
        #expect(YearMonth("2026-13") == nil)
    }

    @Test func addingMonthsClampsToTheMonthEnd() {
        #expect(CalendarDate(year: 2026, month: 8, day: 31).adding(months: 6) == CalendarDate(year: 2027, month: 2, day: 28))
        #expect(CalendarDate(year: 2027, month: 8, day: 31).adding(months: 6) == CalendarDate(year: 2028, month: 2, day: 29))
        #expect(CalendarDate(year: 2026, month: 12, day: 5).adding(months: -12) == CalendarDate(year: 2025, month: 12, day: 5))
        #expect(CalendarDate(year: 2026, month: 12, day: 30).adding(days: 7) == CalendarDate(year: 2027, month: 1, day: 6))
    }

    @Test func displayFormats() {
        let date = CalendarDate(year: 2026, month: 10, day: 30)
        #expect(DisplayFormat.month(date.yearMonth) == "Oct 2026")
        #expect(DisplayFormat.month(YearMonth(year: 2026, month: 9)) == "Sep 2026")
        #expect(DisplayFormat.day(date) == "Oct 30, 2026")
        #expect(DisplayFormat.day(date, omittingYear: 2026) == "Oct 30")
        #expect(DisplayFormat.day(date, omittingYear: 2027) == "Oct 30, 2026")
        #expect(DisplayFormat.longDay(date) == "October 30, 2026")
        #expect(DisplayFormat.money(1300) == "$1,300")
        #expect(DisplayFormat.points(15) == "15")
        #expect(DisplayFormat.points(13.125) == "13.1")
        #expect(DisplayFormat.points(27.5) == "27.5")
    }
}
