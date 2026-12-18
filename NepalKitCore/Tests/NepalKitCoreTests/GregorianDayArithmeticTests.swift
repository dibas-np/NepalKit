// SPDX-License-Identifier: MIT
// Copyright (C) 2026 Dibas Sigdel
import Foundation
@testable import NepalKitCore
import Testing

/// Days are counted with plain arithmetic from 1583; earlier dates follow
/// Foundation's calendar, which is Julian before 15 October 1582.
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
        // Thursday 4 October 1582 was followed by Friday 15 October.
        let lastJulian = GregorianDate(year: 1582, month: 10, day: 4)
        #expect(lastJulian.dayNumber == nil)
        #expect(lastJulian.weekday == 5)
        #expect(lastJulian.advanced(byDays: 1) == GregorianDate(year: 1582, month: 10, day: 15))
        #expect(GregorianDate(year: 1583, month: 1, day: 1).advanced(byDays: -1) == GregorianDate(year: 1582, month: 12, day: 31))
        #expect(lastJulian.noonUTC != nil)
        // 1500 was a Julian leap year.
        #expect(GregorianDate.daysInMonth(year: 1500, month: 2) == 29)
    }
}
