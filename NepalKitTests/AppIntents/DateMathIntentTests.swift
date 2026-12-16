// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import Testing
@testable import NepalKit

@MainActor
struct DateMathIntentTests {
    /// Wednesday, 1 Poush 2083.
    private func december16() throws -> Date { try TestDates.utc(2026, 12, 16, 6, 0) }
    /// Friday, 1 Magh 2083.
    private func january15() throws -> Date { try TestDates.utc(2027, 1, 15, 6, 0) }

    @Test func daysBetweenCountsAndNamesBothDays() throws {
        let ahead = try DaysBetweenIntent.answer(from: nil, to: january15(), now: december16(), timeZone: .nepal, calendar: TestDates.utcCalendar)
        #expect(ahead.days == 30)
        #expect(DaysBetweenIntent.dialog(ahead, monthNames: .transliterated)
            == "30 days from Wednesday, 1 Poush 2083, 16 December 2026 to Friday, 1 Magh 2083, 15 January 2027.")

        let back = try DaysBetweenIntent.answer(
            from: january15(), to: december16(), now: december16(), timeZone: .nepal, calendar: TestDates.utcCalendar
        )
        #expect(back.days == -30)
        #expect(DaysBetweenIntent.dialog(back, monthNames: .transliterated).hasPrefix("Wednesday, 1 Poush 2083, 16 December 2026 is 30 days before"))

        let same = try DaysBetweenIntent.answer(from: nil, to: december16(), now: december16(), timeZone: .nepal, calendar: TestDates.utcCalendar)
        #expect(DaysBetweenIntent.dialog(same, monthNames: .transliterated).hasPrefix("That's the same day"))
    }

    @Test func addingDaysCountsForwardAndBack() throws {
        let later = try AddDaysIntent.answer(30, after: nil, now: december16(), timeZone: .nepal, calendar: TestDates.utcCalendar)
        #expect(AddDaysIntent.dialog(30, later, isToday: true, monthNames: .transliterated)
            == "30 days after today is Friday, 1 Magh 2083, 15 January 2027.")

        let earlier = try AddDaysIntent.answer(-1, after: january15(), now: december16(), timeZone: .nepal, calendar: TestDates.utcCalendar)
        let dialog = AddDaysIntent.dialog(-1, earlier, isToday: false, monthNames: .transliterated)
        #expect(dialog.hasPrefix("1 day before Friday, 1 Magh 2083, 15 January 2027 is Thursday,"))
        #expect(dialog.hasSuffix("14 January 2027."))
        #expect(AddDaysIntent.dialog(0, later, isToday: true, monthNames: .transliterated).hasPrefix("That's Friday"))

        #expect(throws: SiriIntentError.self) {
            try AddDaysIntent.answer(100_000, after: nil, now: december16(), timeZone: .nepal, calendar: TestDates.utcCalendar)
        }
    }

    @Test func theTithiIsTheOneAtKathmanduSunrise() throws {
        let today = try TithiIntent.facts(on: nil, now: december16(), timeZone: .nepal)
        #expect(today.day.bikramSambat.year == 2083 && today.day.bikramSambat.month == 9 && today.day.bikramSambat.day == 1)
        #expect(TithiIntent.dialog(today, isToday: true, monthNames: .transliterated)
            == "Today the tithi at Kathmandu sunrise is \(today.tithi), in the lunar month of \(today.lunarMonth).")
        #expect(TithiIntent.tithi(today, monthNames: .nepali) == today.tithiNepali)

        let then = try TithiIntent.facts(on: january15(), now: december16(), timeZone: .nepal, calendar: TestDates.utcCalendar)
        #expect(TithiIntent.dialog(then, isToday: false, monthNames: .transliterated)
            .hasPrefix("On Friday, 1 Magh 2083, 15 January 2027, the tithi at Kathmandu sunrise is "))
    }

    @Test func theNextTithiIsAheadAndNamed() throws {
        let purnima = try #require(Tithi(paksha: .shukla, day: 15))
        let monthly = try NextTithiIntent.next(.shukla, day: 15, lunarMonth: nil, now: december16(), timeZone: .nepal)
        #expect((0 ... 30).contains(monthly.daysFromToday ?? -1))
        #expect(NextTithiIntent.dialog(.shukla, day: 15, lunarMonth: nil, monthly, monthNames: .transliterated)
            .hasPrefix("\(purnima.fullName(style: .transliterated)) is "))

        let yearly = try NextTithiIntent.next(.krishna, day: 5, lunarMonth: 10, now: december16(), timeZone: .nepal)
        #expect((0 ... 400).contains(yearly.daysFromToday ?? -1))
        let month = LunarMonth(month: 10).name(style: .transliterated)
        #expect(NextTithiIntent.dialog(.krishna, day: 5, lunarMonth: 10, yearly, monthNames: .transliterated).contains(" in \(month) is "))

        #expect(throws: SiriIntentError.self) {
            try NextTithiIntent.next(.shukla, day: 16, lunarMonth: nil, now: december16(), timeZone: .nepal)
        }
    }

    @Test func theIntentsAnswerToday() async throws {
        _ = try await TithiIntent().perform()
        var next = NextTithiIntent()
        next.paksha = .krishna
        next.day = 15
        _ = try await next.perform()
        var between = DaysBetweenIntent()
        between.end = .now
        _ = try await between.perform()
        var add = AddDaysIntent()
        add.days = 7
        _ = try await add.perform()
        #expect(PakshaChoice.shukla.paksha == .shukla && PakshaChoice.krishna.paksha == .krishna)
    }
}
