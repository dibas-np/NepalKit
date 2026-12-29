// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore

/// When an event starts and how long it lasts, on the clock of its own time zone.
public struct EventTime: Hashable, Sendable {
    /// Minutes after midnight.
    public var startMinute: Int
    public var durationMinutes: Int
    public var timeZone: TimeZone

    public init(startMinute: Int, durationMinutes: Int, timeZone: TimeZone) {
        self.startMinute = startMinute
        self.durationMinutes = durationMinutes
        self.timeZone = timeZone
    }

    /// The span that starts on `date`, or nil outside the dataset.
    public func span(startingOn date: BikramSambatDate, in dataset: CalendarDataset = .bundled) -> DateInterval? {
        guard let day = GregorianDate(date, in: dataset), let start = moment(startMinute, after: day),
              let end = moment(startMinute + max(0, durationMinutes), after: day)
        else { return nil }
        return DateInterval(start: start, end: max(start, end))
    }

    /// Read from the clock, so an end stays at its hour when the clocks change overnight.
    private func moment(_ minute: Int, after day: GregorianDate) -> Date? {
        guard let day = day.advanced(byDays: minute / (24 * 60)) else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let minute = minute % (24 * 60)
        return calendar.date(from: DateComponents(year: day.year, month: day.month, day: day.day, hour: minute / 60, minute: minute % 60))
    }
}
