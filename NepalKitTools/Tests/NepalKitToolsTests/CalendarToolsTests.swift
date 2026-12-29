// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import Testing
@testable import NepalKitTools

struct CalendarToolsTests {
    private let tools = CalendarTools(today: GregorianDate(year: 2026, month: 12, day: 16))
    private let poush1 = DayInput(.bikramSambat, year: 2083, month: 9, day: 1)

    @Test func aDayIsDescribedInBothCalendarsAndScripts() throws {
        let day = try tools.day(DayInput(.gregorian, year: 2027, month: 1, day: 15))
        #expect(day.bikramSambat == DayInput(.bikramSambat, year: 2083, month: 10, day: 1))
        #expect(day.bikramSambatText == "1 Magh 2083")
        #expect(day.bikramSambatNepali == "१ माघ २०८३")
        #expect(day.gregorianText == "15 January 2027")
        #expect(day.weekday == "Friday")
        #expect(day.daysFromToday == 30)
        #expect(day.observances.contains { $0.english == "Maghe Sankranti" })
        #expect(!day.isProvisional)
        #expect(try tools.todayFacts().daysFromToday == 0)
    }

    @Test func badDatesAreRefusedWithAReason() {
        #expect(throws: ToolFailure("Poush 2083 has 30 days.")) { try tools.day(DayInput(.bikramSambat, year: 2083, month: 9, day: 31)) }
        #expect(throws: ToolFailure.self) { try tools.day(DayInput(.bikramSambat, year: 2083, month: 13, day: 1)) }
        #expect(throws: ToolFailure.self) { try tools.day(DayInput(.gregorian, year: 2027, month: 2, day: 30)) }
        #expect(throws: ToolFailure("NepalKit's calendar covers 1975 through 2084 BS.")) {
            try tools.day(DayInput(.bikramSambat, year: 2090, month: 1, day: 1))
        }
        #expect(throws: ToolFailure.self) { try tools.adding(10_000, to: poush1) }
        for days in [Int.max, Int.min, Int.max - 20_000] {
            #expect(throws: ToolFailure.self) { try tools.adding(days, to: poush1) }
        }
        #expect(throws: ToolFailure.self) { try tools.day(DayInput(.gregorian, year: 99_999_999_999_999_999, month: 1, day: 1)) }
    }

    @Test func datesAddAndSubtract() throws {
        #expect(try tools.adding(30, to: poush1).bikramSambatText == "1 Magh 2083")
        #expect(try tools.adding(-1, to: poush1).bikramSambatText == "29 Mangsir 2083")
        #expect(try tools.days(from: poush1, to: DayInput(.gregorian, year: 2027, month: 1, day: 15)) == 30)
        #expect(try tools.days(from: DayInput(.gregorian, year: 2027, month: 1, day: 15), to: poush1) == -30)
    }

    @Test func festivalsAreFoundByEitherName() throws {
        #expect(try tools.festival(named: "Maghe").bikramSambatText == "1 Magh 2083")
        #expect(try tools.festival(named: "माघसङ्क्रान्ति").daysFromToday == 30)
        #expect(throws: ToolFailure.self) { try tools.festival(named: "  ") }
        #expect(throws: ToolFailure.self) { try tools.festival(named: "Vijaya Dashami") }
        let dashami = try #require(tools.lastFestival(named: "Vijaya Dashami"))
        #expect(dashami.observance.english.hasPrefix("Vijaya Dashami"))
        #expect(dashami.day.bikramSambat.year == 2083 && (dashami.day.daysFromToday ?? 0) < 0)
        #expect(tools.lastFestival(named: "दशैं") != nil)
        #expect(tools.lastFestival(named: "No such festival") == nil)
        let upcoming = tools.upcoming(3)
        #expect(upcoming.count == 3)
        #expect(upcoming.first?.daysFromToday == 8)
        #expect(upcoming.first?.isPublicHoliday == true)
    }

    @Test func festivalsAreFoundByTheirGazetteName() throws {
        #expect(try tools.festival(named: "माघे सङ्क्रान्ति").bikramSambatText == "1 Magh 2083")
        #expect(try tools.festival(named: "पृथ्वी जयन्ती").bikramSambatText == "27 Poush 2083")
        #expect(try tools.festival(named: "Tamu Lhosar").bikramSambatText == "15 Poush 2083")
        let gaura = try #require(tools.lastFestival(named: "गौरा पर्व"))
        #expect(gaura.observance.english == "Gaura Parva")
    }

    @Test func theTithiIsComputedForAnyDay() throws {
        let today = try tools.tithi(on: poush1)
        #expect(today.tithi == "Shukla Saptami")
        #expect(today.tithiNepali == "शुक्ल सप्तमी")
        #expect(today.tithiNumber == 7)
        #expect(today.lunarMonth == "Mangsir")
        #expect(!today.nakshatra.isEmpty)
        #expect(today.sunrise < today.sunset)
    }

    @Test func aTithiRecursMonthlyOrYearly() throws {
        let purnima = try #require(Tithi(number: 15))
        let monthly = try tools.nextDates(of: purnima, count: 3)
        #expect(monthly.count == 3)
        let away = monthly.compactMap(\.daysFromToday)
        #expect(away == away.sorted() && away.count == 3)
        for day in monthly {
            #expect((14 ... 16).contains(try tools.tithi(on: day.bikramSambat).tithiNumber))
        }
        let yearly = try tools.nextDates(of: purnima, lunarMonth: 10, count: 1)
        #expect(try tools.tithi(on: yearly[0].bikramSambat).lunarMonth == "Magh")
        #expect(throws: ToolFailure.self) { try tools.nextDates(of: purnima, lunarMonth: 13) }
    }

    @Test func theCallWindowIsWhenEveryoneIsAwake() throws {
        let zones = try ["Australia/Sydney", "Asia/Qatar", "Europe/London"].map { try #require(TimeZone(identifier: $0)) }
        let window = try tools.callWindow(zones: zones, reference: .nepal)
        #expect(window.duration == 3 * 3600)
        let apart = try ["Asia/Singapore", "America/Los_Angeles", "Europe/London"].map { try #require(TimeZone(identifier: $0)) }
        #expect(throws: ToolFailure.self) { try tools.callWindow(zones: apart, reference: .nepal) }
    }

    @Test func outsideTheDataThereIsNoToday() throws {
        let late = CalendarTools(today: GregorianDate(year: 2030, month: 1, day: 1))
        #expect(throws: ToolFailure.self) { try late.todayFacts() }
        #expect(throws: ToolFailure.self) { try late.festival(named: "Maghe") }
        let purnima = try #require(Tithi(number: 15))
        #expect(throws: ToolFailure.self) { try late.nextDates(of: purnima) }
        #expect(CalendarTools(now: .now) != nil)
    }
}
