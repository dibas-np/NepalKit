// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore

/// One day in the year view's small months.
struct CalendarYearDay: Hashable {
    let day: Int
    let isToday: Bool
    let isSaturday: Bool
    /// A festival or a nationwide public holiday falls on it.
    let isMarked: Bool
}

/// One of the twelve small months in the year view.
struct CalendarYearMonth: Identifiable, Hashable {
    let month: MonthGridMonth
    /// Empty cells before day 1, for a week that starts on Sunday.
    let leadingBlanks: Int
    let days: [CalendarYearDay]
    let gregorianStart: GregorianDate

    var id: MonthGridMonth { month }

    /// Six weeks of cells, blank before day 1 and after the last day, so every
    /// month is the same height.
    var cells: [CalendarYearDay?] {
        let blanks = [CalendarYearDay?](repeating: nil, count: leadingBlanks)
        let trailing = [CalendarYearDay?](repeating: nil, count: max(0, 42 - leadingBlanks - days.count))
        return blanks + days.map(Optional.some) + trailing
    }
}

extension MonthGridModel {
    /// The twelve months of the shown year.
    var yearMonths: [CalendarYearMonth] {
        (1 ... 12).compactMap { number in
            let month = MonthGridMonth(year: shown.year, month: number)
            guard let lengths = dataset.monthLengths(for: month.year),
                  let start = GregorianDate(BikramSambatDate(year: month.year, month: number, day: 1), in: dataset),
                  let firstWeekday = start.weekday
            else { return nil }
            let days = (1 ... lengths[number - 1]).map { day in
                let date = BikramSambatDate(year: month.year, month: number, day: day)
                return CalendarYearDay(
                    day: day, isToday: date == today,
                    isSaturday: (firstWeekday - 1 + day - 1) % 7 + 1 == MonthGridDay.weeklyHolidayWeekday,
                    isMarked: !festivalCalendar.festivals(on: date).isEmpty || holidayCalendar.scopes(on: date).contains(.nationwide)
                )
            }
            return CalendarYearMonth(month: month, leadingBlanks: firstWeekday - 1, days: days, gregorianStart: start)
        }
    }

    /// Which day of its year `date` is, and how many days the year has.
    func dayOfYear(_ date: BikramSambatDate) -> (day: Int, of: Int)? {
        guard let lengths = dataset.monthLengths(for: date.year), (1 ... 12).contains(date.month) else { return nil }
        return (lengths.prefix(date.month - 1).reduce(0, +) + date.day, lengths.reduce(0, +))
    }

    /// Days from `date` to the next Baisakh 1.
    func daysToNewYear(from date: BikramSambatDate) -> Int? {
        dayOfYear(date).map { $0.of - $0.day + 1 }
    }
}
