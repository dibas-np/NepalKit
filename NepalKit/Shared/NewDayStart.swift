// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore

/// When today's tithi takes over. The date always changes at midnight; at
/// `.sunrise` the tithi and moon wait for sunrise in Kathmandu, as a printed
/// patro does, so the hours before dawn keep yesterday's tithi.
nonisolated enum NewDayStart: String, CaseIterable {
    case midnight
    case sunrise

    /// The panchang in force at `now`, for the day that is today in `timeZone`.
    func panchang(now: Date, timeZone: TimeZone, in dataset: CalendarDataset = AppData.dataset) -> DayPanchang? {
        BikramSambatDate.today(now: now, timeZone: timeZone, in: dataset).flatMap { panchang(for: $0, now: now, in: dataset) }
    }

    /// The panchang in force on `today` at `now`: the day before's while it is before `today`'s sunrise.
    func panchang(for today: BikramSambatDate, now: Date, in dataset: CalendarDataset = AppData.dataset) -> DayPanchang? {
        guard let day = DayPanchang(today, in: dataset) else { return nil }
        guard self == .sunrise, now < day.sunrise else { return day }
        return Self.panchang(on: GregorianDate(today, in: dataset)?.advanced(byDays: -1), in: dataset) ?? day
    }

    /// The next Kathmandu sunrise after `date`, or nil past the supported range.
    static func nextSunrise(after date: Date, in dataset: CalendarDataset = AppData.dataset) -> Date? {
        let today = GregorianDate.today(now: date, timeZone: .nepal)
        return [today, today?.advanced(byDays: 1)].lazy
            .compactMap { panchang(on: $0, in: dataset)?.sunrise }
            .first { $0 > date }
    }

    private static func panchang(on day: GregorianDate?, in dataset: CalendarDataset) -> DayPanchang? {
        day.flatMap { BikramSambatDate($0, in: dataset) }.flatMap { DayPanchang($0, in: dataset) }
    }
}
