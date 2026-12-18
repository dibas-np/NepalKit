// SPDX-License-Identifier: MIT
// Copyright (C) 2026 Dibas Sigdel
import Foundation

/// A civil day in the Gregorian calendar, independent of any time zone.
///
/// The components are stored unchecked; anything computed from an impossible
/// date such as February 30 returns nil.
public struct GregorianDate: Hashable, Sendable, Codable {
    public let year: Int
    public let month: Int
    public let day: Int

    public init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }
}

extension GregorianDate: Comparable {
    public static func < (lhs: GregorianDate, rhs: GregorianDate) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }
}

extension GregorianDate {
    /// The Gregorian date of a Bikram Sambat date, or nil if the Bikram
    /// Sambat date does not exist or is outside the dataset's supported range.
    public init?(_ bikramSambat: BikramSambatDate, in dataset: CalendarDataset = .bundled) {
        guard let targetIndex = absoluteDayIndex(bikramSambat, in: dataset),
              let anchorIndex = absoluteDayIndex(dataset.anchorBikramSambat, in: dataset),
              let anchor = dataset.anchorGregorian.dayNumber,
              let converted = GregorianDate(dayNumber: anchor + targetIndex - anchorIndex)
        else { return nil }
        self = converted
    }

    /// The civil day at `now` in `timeZone`, Nepal Time by default.
    public static func today(now: Date = Date(), timeZone: TimeZone = .nepal) -> GregorianDate? {
        let components = ClockCalendars.gregorian(timeZone: timeZone).dateComponents([.year, .month, .day], from: now)
        guard let year = components.year, let month = components.month, let day = components.day else { return nil }
        return GregorianDate(year: year, month: month, day: day)
    }

    /// The weekday, 1 (Sunday) through 7 (Saturday), or nil if the date does
    /// not exist. Needs no dataset.
    public var weekday: Int? {
        if let number = dayNumber { return ((number % 7 + 7 + 4) % 7) + 1 }
        return utcDate(from: self).map { utcGregorian.component(.weekday, from: $0) }
    }

    /// The date `days` days later (earlier, for a negative value), or nil if
    /// this date does not exist or the result is past what Foundation can name.
    public func advanced(byDays days: Int) -> GregorianDate? {
        if let number = dayNumber {
            let (target, overflow) = number.addingReportingOverflow(days)
            if overflow { return nil }
            if let later = GregorianDate(dayNumber: target) { return later }
        }
        // Foundation clamps a far date, or ignores a huge count, instead of failing.
        guard let start = utcDate(from: self),
              let later = utcGregorian.date(byAdding: .day, value: days, to: start).flatMap(GregorianDate.init(utcDate:)),
              utcDate(from: later)?.timeIntervalSince(start) == Double(days) * 86400
        else { return nil }
        return later
    }

    /// The date as an instant at noon UTC, or nil if it does not exist.
    ///
    /// Noon keeps the instant on the named day in zones from UTC−12 through
    /// UTC+11:59.
    public var noonUTC: Date? {
        if let number = dayNumber { return Date(timeIntervalSince1970: (Double(number) + 0.5) * 86400) }
        return utcDate(from: self)?.addingTimeInterval(12 * 60 * 60)
    }

    /// The number of days in a Gregorian month, or nil if `month` is outside
    /// 1–12.
    public static func daysInMonth(year: Int, month: Int) -> Int? {
        guard (1 ... 12).contains(month) else { return nil }
        if arithmeticYears.contains(year) { return monthLength(year: year, month: month) }
        var components = DateComponents()
        components.year = year
        components.month = month
        guard let date = utcGregorian.date(from: components),
              let range = utcGregorian.range(of: .day, in: .month, for: date)
        else { return nil }
        return range.count
    }

    init?(utcDate date: Date) {
        let components = utcGregorian.dateComponents([.year, .month, .day], from: date)
        guard let year = components.year, let month = components.month, let day = components.day else { return nil }
        self.init(year: year, month: month, day: day)
    }
}

extension GregorianDate {
    /// From 1583 Foundation's Gregorian calendar is purely Gregorian, so days
    /// are counted with plain arithmetic there; earlier dates go through it,
    /// and so do later ones past 9999, which keeps the arithmetic from overflowing.
    static let arithmeticYears = 1583 ... 9999

    /// Days since 1 January 1970, or nil if the date doesn't exist or is
    /// outside 1583–9999. Howard Hinnant's days-from-civil, which needs no Calendar.
    var dayNumber: Int? {
        guard Self.arithmeticYears.contains(year), (1 ... 12).contains(month),
              (1 ... Self.monthLength(year: year, month: month)).contains(day)
        else { return nil }
        let shifted = month <= 2 ? year - 1 : year
        let era = shifted / 400
        let yearOfEra = shifted - era * 400
        let dayOfYear = (153 * ((month + 9) % 12) + 2) / 5 + day - 1
        let dayOfEra = yearOfEra * 365 + yearOfEra / 4 - yearOfEra / 100 + dayOfYear
        return era * 146_097 + dayOfEra - 719_468
    }

    init?(dayNumber number: Int) {
        let (shifted, overflow) = number.addingReportingOverflow(719_468)
        guard !overflow, shifted >= 0 else { return nil }
        let era = shifted / 146_097
        let dayOfEra = shifted - era * 146_097
        let yearOfEra = (dayOfEra - dayOfEra / 1460 + dayOfEra / 36524 - dayOfEra / 146_096) / 365
        let dayOfYear = dayOfEra - (365 * yearOfEra + yearOfEra / 4 - yearOfEra / 100)
        let monthIndex = (5 * dayOfYear + 2) / 153
        let day = dayOfYear - (153 * monthIndex + 2) / 5 + 1
        let month = monthIndex < 10 ? monthIndex + 3 : monthIndex - 9
        let year = yearOfEra + era * 400 + (month <= 2 ? 1 : 0)
        guard Self.arithmeticYears.contains(year) else { return nil }
        self.init(year: year, month: month, day: day)
    }

    static func monthLength(year: Int, month: Int) -> Int {
        let leap = year.isMultiple(of: 4) && (!year.isMultiple(of: 100) || year.isMultiple(of: 400))
        return [31, leap ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][month - 1]
    }
}
