// SPDX-License-Identifier: MIT
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import Testing
import NepalKitCore

struct LunarRecurrenceTests {
    private let baisakh1 = BikramSambatDate(year: 2083, month: 1, day: 1)

    private func tithi(_ paksha: Paksha, _ day: Int) throws -> Tithi {
        try #require(Tithi(paksha: paksha, day: day))
    }

    private func nextDay(_ date: BikramSambatDate) throws -> BikramSambatDate {
        try #require(GregorianDate(date)?.advanced(byDays: 1).flatMap { BikramSambatDate($0) })
    }

    private func previousDay(_ date: BikramSambatDate) throws -> BikramSambatDate {
        try #require(GregorianDate(date)?.advanced(byDays: -1).flatMap { BikramSambatDate($0) })
    }

    /// Every festival the 2083 Panchanga keeps by its sunrise tithi recurs on its own date.
    @Test(arguments: PanchangTests.sunriseObservances)
    func aYearlyTithiFindsTheFestivalsDate(_ observance: PanchangTests.Observance) throws {
        let day = try #require(LunarDay(month: observance.month, tithi: try tithi(observance.paksha, observance.day)))
        #expect(LunarRecurrence.yearly(day).occurrences(from: baisakh1, count: 1) == [observance.date])
    }

    @Test func aYearlyTithiRecursOncePerYearInItsMonth() throws {
        let dashami = try #require(LunarDay(month: 6, tithi: try tithi(.shukla, 10)))
        let dates = LunarRecurrence.yearly(dashami).occurrences(from: baisakh1, count: 2)
        #expect(dates.count == 2)
        #expect(dates.first == BikramSambatDate(year: 2083, month: 7, day: 4))
        #expect(dates.last?.year == 2084)
        for date in dates {
            let day = try #require(DayPanchang(date))
            #expect(day.lunarMonth == LunarMonth(month: 6))
        }
    }

    @Test func aDateItselfCountsAsTheFirstOccurrence() throws {
        let buddhaJayanti = BikramSambatDate(year: 2083, month: 1, day: 18)
        let day = try #require(LunarDay(buddhaJayanti))
        #expect(LunarRecurrence.yearly(day).occurrences(from: buddhaJayanti, count: 1) == [buddhaJayanti])
        let afterIt = try nextDay(buddhaJayanti)
        #expect(LunarRecurrence.yearly(day).occurrences(from: afterIt, count: 1).first?.year == 2084)
    }

    /// 2083 has an adhik Jestha (May to June 2026); a yearly date skips it.
    @Test func aYearlyDateFallsInTheRegularMonthNotTheAdhikOne() throws {
        let jesthaPanchami = try #require(LunarDay(month: 2, tithi: try tithi(.shukla, 5)))
        let date = try #require(LunarRecurrence.yearly(jesthaPanchami).occurrences(from: baisakh1, count: 1).first)
        #expect(DayPanchang(date)?.lunarMonth == LunarMonth(month: 2))
        let monthly = LunarRecurrence.monthly(try tithi(.shukla, 5)).occurrences(from: baisakh1, count: 3)
        #expect(monthly.compactMap { DayPanchang($0)?.lunarMonth } == [
            LunarMonth(month: 1), LunarMonth(month: 2, isAdhik: true), LunarMonth(month: 2),
        ])
    }

    /// A year of Ekadashis, checked against each day's sunrise tithi, and the
    /// skipped and repeated rules wherever they apply.
    @Test(arguments: [1, 8, 11, 15, 23, 30])
    func monthlyOccurrencesFollowTheSunriseRules(_ number: Int) throws {
        let target = try #require(Tithi(number: number))
        let dates = LunarRecurrence.monthly(target).occurrences(from: baisakh1, count: 13)
        #expect(dates.count == 13)
        for date in dates {
            let day = try #require(DayPanchang(date))
            if day.tithi == target {
                // Repeated: the first sunrise, so the day before has another tithi.
                #expect(DayPanchang(try previousDay(date))?.tithi != target, "\(date)")
            } else {
                // Skipped: no sunrise has it; it begins and ends on this day.
                #expect(day.tithi.number % 30 + 1 == target.number, "\(date)")
                #expect(DayPanchang(try nextDay(date))?.tithi.number == target.number % 30 + 1, "\(date)")
            }
        }
        #expect(zip(dates, dates.dropFirst()).allSatisfy { $0 < $1 })
    }

    @Test func occurrencesStopAtTheEndOfTheSupportedRange() throws {
        let chaitra2084 = BikramSambatDate(year: 2084, month: 12, day: 1)
        let day = try #require(LunarDay(month: 1, tithi: try tithi(.shukla, 15)))
        #expect(LunarRecurrence.yearly(day).occurrences(from: chaitra2084, count: 3).isEmpty)
        #expect(LunarRecurrence.monthly(try tithi(.shukla, 15)).occurrences(from: chaitra2084, count: 3).count <= 1)
        #expect(LunarRecurrence.monthly(try tithi(.shukla, 15)).occurrences(from: baisakh1, count: 0).isEmpty)
    }

    @Test func aLunarDayNeedsARealMonth() throws {
        #expect(LunarDay(month: 0, tithi: try tithi(.shukla, 1)) == nil)
        #expect(LunarDay(month: 13, tithi: try tithi(.shukla, 1)) == nil)
        #expect(LunarDay(BikramSambatDate(year: 2100, month: 1, day: 1)) == nil)
        #expect(LunarRecurrence.monthly(try tithi(.krishna, 8)).tithi == (try tithi(.krishna, 8)))
    }

    @Test func recurrencesRoundTripThroughJSON() throws {
        let day = try #require(LunarDay(month: 6, tithi: try tithi(.shukla, 10)))
        for recurrence in [LunarRecurrence.yearly(day), .monthly(try tithi(.krishna, 14))] {
            let data = try JSONEncoder().encode(recurrence)
            #expect(try JSONDecoder().decode(LunarRecurrence.self, from: data) == recurrence)
        }
    }
}
