// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore

nonisolated enum NewDayStart: String, CaseIterable {
    case midnight
    case sunrise

    func panchang(now: Date, timeZone: TimeZone, in dataset: CalendarDataset = AppData.dataset) -> DayPanchang? {
        BikramSambatDate.today(now: now, timeZone: timeZone, in: dataset).flatMap { panchang(for: $0, now: now, in: dataset) }
    }

    func panchang(for today: BikramSambatDate, now: Date, in dataset: CalendarDataset = AppData.dataset) -> DayPanchang? {
        guard let day = DayPanchang(today, in: dataset) else { return nil }
        guard self == .sunrise, now < day.sunrise else { return day }
        return Self.panchang(on: GregorianDate(today, in: dataset)?.advanced(byDays: -1), in: dataset) ?? day
    }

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
