// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore

struct CalendarYearDay: Hashable {
    let day: Int
    let isToday: Bool
    let isWeeklyHoliday: Bool
    let isFestival: Bool
    let isPublicHoliday: Bool
}

struct CalendarYearMonth: Identifiable, Hashable {
    let month: MonthGridMonth
    let leadingBlanks: Int
    let days: [CalendarYearDay]
    let gregorianStart: GregorianDate

    var id: MonthGridMonth { month }

    var cells: [CalendarYearDay?] {
        let blanks = [CalendarYearDay?](repeating: nil, count: leadingBlanks)
        let trailing = [CalendarYearDay?](repeating: nil, count: max(0, 42 - leadingBlanks - days.count))
        return blanks + days.map(Optional.some) + trailing
    }
}

extension MonthGridModel {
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
                    isWeeklyHoliday: start.advanced(byDays: day - 1)?.isWeeklyHoliday ?? false,
                    isFestival: !festivalCalendar.festivals(on: date).isEmpty,
                    isPublicHoliday: holidayCalendar.isNationwideHoliday(date)
                )
            }
            return CalendarYearMonth(month: month, leadingBlanks: firstWeekday - 1, days: days, gregorianStart: start)
        }
    }

    func dayOfYear(_ date: BikramSambatDate) -> (day: Int, of: Int)? {
        guard let lengths = dataset.monthLengths(for: date.year), (1 ... 12).contains(date.month) else { return nil }
        return (lengths.prefix(date.month - 1).reduce(0, +) + date.day, lengths.reduce(0, +))
    }

    func daysToNewYear(from date: BikramSambatDate) -> Int? {
        dayOfYear(date).map { $0.of - $0.day + 1 }
    }
}
