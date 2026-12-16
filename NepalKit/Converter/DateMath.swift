// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore

/// An age in Bikram Sambat years, months and days.
struct BikramSambatAge: Equatable {
    let years: Int
    let months: Int
    let days: Int
}

/// Arithmetic on Bikram Sambat dates. Every answer is nil outside the
/// supported range: a date the dataset doesn't hold is refused, not guessed.
enum DateMath {
    /// Days from `from` to `to`, negative when `to` is earlier.
    static func days(from: BikramSambatDate, to: BikramSambatDate, in dataset: CalendarDataset = AppData.dataset) -> Int? {
        guard let start = GregorianDate(from, in: dataset), let end = GregorianDate(to, in: dataset) else { return nil }
        return start.days(until: end)
    }

    static func adding(_ days: Int, to date: BikramSambatDate, in dataset: CalendarDataset = AppData.dataset) -> BikramSambatDate? {
        GregorianDate(date, in: dataset)?.advanced(byDays: days).flatMap { BikramSambatDate($0, in: dataset) }
    }

    /// How old someone born on `born` is on `on`, counted in Bikram Sambat months.
    static func age(born: BikramSambatDate, on: BikramSambatDate, in dataset: CalendarDataset = AppData.dataset) -> BikramSambatAge? {
        guard GregorianDate(born, in: dataset) != nil, GregorianDate(on, in: dataset) != nil, born <= on else { return nil }
        var years = on.year - born.year
        var months = on.month - born.month
        var days = on.day - born.day
        if days < 0 {
            months -= 1
            let previous = on.month == 1 ? (on.year - 1, 12) : (on.year, on.month - 1)
            days += dataset.monthLengths(for: previous.0)?[previous.1 - 1] ?? 30
        }
        if months < 0 {
            years -= 1
            months += 12
        }
        return BikramSambatAge(years: years, months: months, days: days)
    }
}
