// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore

/// Which calendar a date is written in.
public enum CalendarKind: String, Codable, Sendable, CaseIterable {
    case bikramSambat
    case gregorian
}

/// A date as someone (or a model) gave it: checked against the calendar before
/// any tool uses it.
public struct DayInput: Codable, Hashable, Sendable {
    public let calendar: CalendarKind
    public let year: Int
    public let month: Int
    public let day: Int

    public init(_ calendar: CalendarKind, year: Int, month: Int, day: Int) {
        self.calendar = calendar
        self.year = year
        self.month = month
        self.day = day
    }

    public init(_ date: BikramSambatDate) {
        self.init(.bikramSambat, year: date.year, month: date.month, day: date.day)
    }

    public init(_ date: GregorianDate) {
        self.init(.gregorian, year: date.year, month: date.month, day: date.day)
    }

    /// The Bikram Sambat day this names, or why it names none.
    public func resolve(in dataset: CalendarDataset = .bundled) throws(ToolFailure) -> BikramSambatDate {
        switch calendar {
        case .bikramSambat:
            guard let lengths = dataset.monthLengths(for: year) else { throw ToolFailure(Self.outside(dataset)) }
            guard (1 ... 12).contains(month) else { throw ToolFailure("A Bikram Sambat month is 1 (Baisakh) through 12 (Chaitra).") }
            guard (1 ... lengths[month - 1]).contains(day) else {
                let name = BikramSambatDate.monthName(month, style: .transliterated)
                throw ToolFailure("\(name) \(year) has \(lengths[month - 1]) days.")
            }
            return BikramSambatDate(year: year, month: month, day: day)
        case .gregorian:
            guard let length = GregorianDate.daysInMonth(year: year, month: month), (1 ... length).contains(day) else {
                throw ToolFailure("\(year)-\(month)-\(day) is not a real Gregorian date.")
            }
            guard let date = BikramSambatDate(GregorianDate(year: year, month: month, day: day), in: dataset) else {
                throw ToolFailure(Self.outside(dataset))
            }
            return date
        }
    }

    static func outside(_ dataset: CalendarDataset) -> String {
        "NepalKit's calendar covers \(dataset.supportedRange.lowerBound) through \(dataset.supportedRange.upperBound) BS."
    }
}
