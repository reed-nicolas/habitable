import Foundation

/// A day in America/Los_Angeles, stored as "YYYY-MM-DD".
struct CalendarDate: Hashable, Comparable, Sendable, Codable, CustomStringConvertible {
    let year: Int
    let month: Int
    let day: Int

    static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Los_Angeles")!
        return calendar
    }()

    init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    init?(_ string: String) {
        guard let parts = string.dashedNumbers(widths: [4, 2, 2]),
              (1...12).contains(parts[1]),
              (1...Self.daysInMonth(year: parts[0], month: parts[1])).contains(parts[2])
        else { return nil }
        self.init(year: parts[0], month: parts[1], day: parts[2])
    }

    init(_ date: Date) {
        let parts = Self.calendar.dateComponents([.year, .month, .day], from: date)
        self.init(year: parts.year!, month: parts.month!, day: parts.day!)
    }

    init(from decoder: Decoder) throws {
        let string = try decoder.singleValueContainer().decode(String.self)
        guard let date = CalendarDate(string) else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Invalid date \(string)"))
        }
        self = date
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(description)
    }

    var description: String {
        String(format: "%04d-%02d-%02d", year, month, day)
    }

    var yearMonth: YearMonth { YearMonth(year: year, month: month) }

    /// Noon in Los Angeles, so the day never shifts when shown in another time zone.
    var date: Date {
        Self.calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    /// Keeps the day of month and clamps it to the target month's last day.
    func adding(months: Int) -> CalendarDate {
        let total = year * 12 + (month - 1) + months
        let newYear = total / 12
        let newMonth = total % 12 + 1
        return CalendarDate(year: newYear, month: newMonth, day: min(day, Self.daysInMonth(year: newYear, month: newMonth)))
    }

    func adding(days: Int) -> CalendarDate {
        CalendarDate(Self.calendar.date(byAdding: .day, value: days, to: date)!)
    }

    /// True while `asOf` is on or before the calendar anniversary `months` after this date.
    func isCurrent(months: Int, asOf: CalendarDate) -> Bool {
        asOf <= adding(months: months)
    }

    static func < (lhs: CalendarDate, rhs: CalendarDate) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }

    static func daysInMonth(year: Int, month: Int) -> Int {
        switch month {
        case 2: (year % 4 == 0 && year % 100 != 0) || year % 400 == 0 ? 29 : 28
        case 4, 6, 9, 11: 30
        default: 31
        }
    }
}

/// A month stored as "YYYY-MM". Counts as its first day in every rule.
struct YearMonth: Hashable, Comparable, Sendable, Codable, CustomStringConvertible {
    let year: Int
    let month: Int

    init(year: Int, month: Int) {
        self.year = year
        self.month = month
    }

    init?(_ string: String) {
        guard let parts = string.dashedNumbers(widths: [4, 2]), (1...12).contains(parts[1]) else { return nil }
        self.init(year: parts[0], month: parts[1])
    }

    init(from decoder: Decoder) throws {
        let string = try decoder.singleValueContainer().decode(String.self)
        guard let month = YearMonth(string) else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Invalid month \(string)"))
        }
        self = month
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(description)
    }

    var description: String { String(format: "%04d-%02d", year, month) }

    var firstDay: CalendarDate { CalendarDate(year: year, month: month, day: 1) }

    static func < (lhs: YearMonth, rhs: YearMonth) -> Bool {
        (lhs.year, lhs.month) < (rhs.year, rhs.month)
    }
}

private extension String {
    /// Splits "2026-12-05" into numbers, requiring exactly these digit counts between single dashes.
    func dashedNumbers(widths: [Int]) -> [Int]? {
        let parts = split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == widths.count,
              zip(parts, widths).allSatisfy({ part, width in part.utf8.count == width && part.utf8.allSatisfy { (48...57).contains($0) } })
        else { return nil }
        return parts.map { Int($0)! }
    }
}
