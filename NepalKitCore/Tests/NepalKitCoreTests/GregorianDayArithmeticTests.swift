// SPDX-License-Identifier: MIT
// Copyright (C) 2026 Dibas Sigdel
import Foundation
@testable import NepalKitCore
import Testing

struct GregorianDayArithmeticTests {
    @Test func daysCountFromTheStartOf1970() throws {
        #expect(GregorianDate(year: 1970, month: 1, day: 1).dayNumber == 0)
        #expect(GregorianDate(year: 2026, month: 12, day: 18).dayNumber == 20_805)
        #expect(GregorianDate(dayNumber: 20_805) == GregorianDate(year: 2026, month: 12, day: 18))
        #expect(GregorianDate(year: 2026, month: 12, day: 18).weekday == 6)
        #expect(GregorianDate(year: 2024, month: 2, day: 28).advanced(byDays: 1) == GregorianDate(year: 2024, month: 2, day: 29))
        #expect(GregorianDate(year: 2026, month: 12, day: 18).noonUTC == Date(timeIntervalSince1970: 20_805.5 * 86400))
        #expect([GregorianDate.daysInMonth(year: 2024, month: 2), GregorianDate.daysInMonth(year: 2100, month: 2),
                 GregorianDate.daysInMonth(year: 2000, month: 2)] == [29, 28, 29])
    }

    @Test func impossibleDatesHaveNoDayNumber() {
        for date in [GregorianDate(year: 2026, month: 2, day: 30), GregorianDate(year: 2026, month: 13, day: 1),
                     GregorianDate(year: 2026, month: 4, day: 0)] {
            #expect(date.dayNumber == nil && date.weekday == nil && date.advanced(byDays: 1) == nil && date.noonUTC == nil)
        }
        #expect(GregorianDate.daysInMonth(year: 2026, month: 13) == nil)
        #expect(GregorianDate(dayNumber: -200_000) == nil)
    }

    @Test func datesBefore1583FollowFoundationsCalendar() {
        let lastJulian = GregorianDate(year: 1582, month: 10, day: 4)
        #expect(lastJulian.dayNumber == nil)
        #expect(lastJulian.weekday == 5)
        #expect(lastJulian.advanced(byDays: 1) == GregorianDate(year: 1582, month: 10, day: 15))
        #expect(GregorianDate(year: 1583, month: 1, day: 1).advanced(byDays: -1) == GregorianDate(year: 1582, month: 12, day: 31))
        #expect(lastJulian.noonUTC != nil)
        #expect(GregorianDate.daysInMonth(year: 1500, month: 2) == 29)
    }

    @Test func extremeDatesAndCountsAreNilNotATrap() {
        let huge = GregorianDate(year: 99_999_999_999_999_999, month: 1, day: 1)
        #expect(huge.dayNumber == nil && huge.weekday == nil && huge.advanced(byDays: 1) == nil)
        #expect(GregorianDate(dayNumber: .max) == nil && GregorianDate(dayNumber: .min) == nil)
        let day = GregorianDate(year: 2026, month: 12, day: 18)
        for days in [Int.max, Int.min, Int.max - 20_000, Int.min + 20_000, 1_000_000_000, -10_000_000] {
            #expect(day.advanced(byDays: days) == nil)
        }
        #expect(GregorianDate(year: 1500, month: 1, day: 1).advanced(byDays: .max) == nil)
    }

    @Test func datesAfter9999FollowFoundationsCalendar() {
        let last = GregorianDate(year: 9999, month: 12, day: 31)
        #expect(last.advanced(byDays: 1) == GregorianDate(year: 10000, month: 1, day: 1))
        #expect(GregorianDate(year: 10000, month: 1, day: 1).weekday == 7)
        #expect(GregorianDate(year: 10000, month: 1, day: 1).advanced(byDays: -1) == last)
    }

    @Test(arguments: [10_000, 1 << 31, 1 << 32, 1_000_000_000_000, 1_000_000_000_000_000, 1_000_000_000_000_000_000, .max, .min, 0, -1])
    func anyYearIsAnsweredOrNilWithoutATrap(_ year: Int) {
        let date = GregorianDate(year: year, month: 1, day: 1)
        _ = (date.weekday, date.noonUTC, GregorianDate.daysInMonth(year: year, month: 2))
        for days in [1, -1, Int.max, Int.min] { _ = date.advanced(byDays: days) }
    }
}
