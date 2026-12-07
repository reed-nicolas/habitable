import Foundation

/// Fixed English formats from screen spec 0.1, independent of the device locale.
enum DisplayFormat {
    private static let monthNames = ["January", "February", "March", "April", "May", "June", "July",
                                     "August", "September", "October", "November", "December"]
    private static let usNumbers = Locale(identifier: "en_US")

    static func shortMonthName(_ month: Int) -> String {
        String(monthNames[month - 1].prefix(3))
    }

    /// "Oct 2026"
    static func month(_ month: YearMonth) -> String {
        "\(shortMonthName(month.month)) \(month.year)"
    }

    /// "Oct 30, 2026"
    static func day(_ date: CalendarDate) -> String {
        "\(shortMonthName(date.month)) \(date.day), \(date.year)"
    }

    /// "Dec 2" in the reference year, "Dec 2, 2025" otherwise.
    static func day(_ date: CalendarDate, omittingYear year: Int) -> String {
        date.year == year ? "\(shortMonthName(date.month)) \(date.day)" : day(date)
    }

    /// "December 5, 2026", for letters and the City inspection request.
    static func longDay(_ date: CalendarDate) -> String {
        "\(monthNames[date.month - 1]) \(date.day), \(date.year)"
    }

    /// "$1,300"
    static func money(_ dollars: Int) -> String {
        "$" + dollars.formatted(.number.locale(usNumbers))
    }

    /// At most one decimal, trailing ".0" dropped: "15", "13.1", "27.5".
    static func points(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...1)).locale(usNumbers))
    }
}
