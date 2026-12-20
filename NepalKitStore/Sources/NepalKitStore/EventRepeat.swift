// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore

/// How a personal event repeats.
public enum EventRepeat: String, Codable, CaseIterable, Sendable {
    case never
    /// Every year on the same Bikram Sambat date.
    case yearlyOnDate
    /// Every year on the same tithi in the same lunar month: a tithi birthday.
    case yearlyOnTithi
    /// Every lunar month on the same tithi.
    case monthlyOnTithi

    public var followsTheMoon: Bool { self == .yearlyOnTithi || self == .monthlyOnTithi }

    /// Up to `count` dates of an event that starts on `start`, from `from` on.
    /// A yearly date on a day a year lacks, such as Chaitra 31, falls on the
    /// month's last day. Fewer dates when the supported range ends first.
    public func dates(
        startingOn start: BikramSambatDate, lunarDay: LunarDay?, from: BikramSambatDate, count: Int,
        in dataset: CalendarDataset = .bundled
    ) -> [BikramSambatDate] {
        guard count > 0 else { return [] }
        switch self {
        case .never:
            return start >= from && GregorianDate(start, in: dataset) != nil ? [start] : []
        case .yearlyOnDate:
            return Self.yearlyDates(of: start, from: max(start, from), count: count, in: dataset)
        case .yearlyOnTithi, .monthlyOnTithi:
            guard let lunarDay = lunarDay ?? LunarDay(start, in: dataset) else { return [] }
            let recurrence: LunarRecurrence = self == .yearlyOnTithi ? .yearly(lunarDay) : .monthly(lunarDay.tithi)
            return recurrence.occurrences(from: max(start, from), count: count, in: dataset)
        }
    }

    private static func yearlyDates(
        of start: BikramSambatDate, from: BikramSambatDate, count: Int, in dataset: CalendarDataset
    ) -> [BikramSambatDate] {
        var dates: [BikramSambatDate] = []
        guard from.year <= dataset.supportedRange.upperBound else { return [] }
        for year in from.year ... dataset.supportedRange.upperBound {
            guard let lengths = dataset.monthLengths(for: year), lengths.indices.contains(start.month - 1) else { break }
            let length = lengths[start.month - 1]
            let date = BikramSambatDate(year: year, month: start.month, day: min(start.day, length))
            guard date >= from else { continue }
            dates.append(date)
            if dates.count == count { break }
        }
        return dates
    }
}
