// SPDX-License-Identifier: MIT
// Copyright (C) 2026 Dibas Sigdel
import Foundation

/// A day of the lunar year: a tithi in a purnimanta month, such as
/// Ashwin Shukla Dashami. A tithi birthday recurs on one.
public struct LunarDay: Hashable, Sendable, Codable {
    /// 1 (Baisakh) through 12 (Chaitra), as in `LunarMonth`.
    public let month: Int
    public let tithi: Tithi

    /// Nil unless `month` is 1 through 12.
    public init?(month: Int, tithi: Tithi) {
        guard (1...12).contains(month) else { return nil }
        self.month = month
        self.tithi = tithi
    }

    /// The lunar day of `date`: its sunrise tithi in its lunar month.
    public init?(_ date: BikramSambatDate, in dataset: CalendarDataset = .bundled) {
        guard let day = DayPanchang(date, in: dataset) else { return nil }
        self.init(month: day.lunarMonth.month, tithi: day.tithi)
    }
}

/// A date that repeats by the Moon rather than by the Bikram Sambat calendar.
///
/// Each occurrence is a Kathmandu day, found by these rules:
/// - A tithi falls on the day whose sunrise it is in force at, as a Panchanga
///   prints it.
/// - A repeated tithi, in force at two sunrises, falls on the first of them.
/// - A skipped tithi, which begins and ends between two sunrises, falls on
///   the day it passes in.
/// - A yearly date falls in the regular month of its name. In a year with an
///   adhik month of that name, the adhik month is passed over. A monthly date
///   recurs in every lunar month, adhik months included.
public enum LunarRecurrence: Hashable, Sendable, Codable {
    /// The same tithi in the same lunar month every year.
    case yearly(LunarDay)
    /// The same tithi every lunar month.
    case monthly(Tithi)

    public var tithi: Tithi {
        switch self {
        case .yearly(let day): day.tithi
        case .monthly(let tithi): tithi
        }
    }

    /// Up to `count` occurrences on or after `date`, in order. Fewer when the
    /// dataset's supported range ends first.
    public func occurrences(
        from date: BikramSambatDate, count: Int, in dataset: CalendarDataset = .bundled
    ) -> [BikramSambatDate] {
        guard count > 0, let first = GregorianDate(date, in: dataset), let noon = first.noonUTC else { return [] }
        // Start two days early so a tithi already in force on `date` is found.
        var searchFrom = Astronomy.julianDay(noon) - 2
        var found: [BikramSambatDate] = []
        // A yearly date needs up to 13 lunar months per occurrence.
        for _ in 0 ..< (count + 1) * 14 {
            guard let occurrence = nextTithi(after: searchFrom, in: dataset) else { break }
            searchFrom = occurrence.ends
            guard occurrence.date >= date, matches(occurrence.month) else { continue }
            found.append(occurrence.date)
            if found.count == count { break }
        }
        return found
    }

    private func matches(_ month: LunarMonth) -> Bool {
        switch self {
        case .yearly(let day): month == LunarMonth(month: day.month)
        case .monthly: true
        }
    }

    private struct Occurrence {
        let date: BikramSambatDate
        let month: LunarMonth
        let ends: Double
    }

    /// The next time this tithi is in force after `jd`, and the day it falls on.
    private func nextTithi(after jd: Double, in dataset: CalendarDataset) -> Occurrence? {
        let starts = Astronomy.nextElongation(Double(tithi.number - 1) * 12, after: jd)
        let ends = Astronomy.nextElongation(Double(tithi.number % 30) * 12, after: starts)
        // The first sunrise inside the tithi, or the day it passes in when none is.
        guard let before = Self.kathmanduDay(containing: starts),
              let after = before.advanced(byDays: 1),
              let date = BikramSambatDate(Self.sunrise(on: after).map { $0 < ends } == true ? after : before, in: dataset)
        else { return nil }
        let month = DayPanchang.lunarMonth(at: (starts + ends) / 2, paksha: tithi.paksha)
        return Occurrence(date: date, month: month, ends: ends)
    }

    /// The Kathmandu day, sunrise to sunrise, that `jd` falls in.
    private static func kathmanduDay(containing jd: Double) -> GregorianDate? {
        GregorianDate.today(now: Astronomy.date(julianDay: jd), timeZone: .nepal).flatMap { civil in
            sunrise(on: civil).map { jd < $0 } == true ? civil.advanced(byDays: -1) : civil
        }
    }

    private static func sunrise(on day: GregorianDate) -> Double? {
        day.noonUTC.flatMap { noon in
            let localNoon = Astronomy.julianDay(noon) - Double(TimeZone.nepal.secondsFromGMT()) / 86400
            return Astronomy.sunriseAndSunset(nearJulianDay: localNoon)?.rise
        }
    }
}
