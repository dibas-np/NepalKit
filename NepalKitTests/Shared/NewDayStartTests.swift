// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import Testing
@testable import NepalKit

@MainActor
struct NewDayStartTests {
    private let poush1 = BikramSambatDate(year: 2083, month: 9, day: 1)

    private func sunrise(_ date: BikramSambatDate) throws -> Date {
        try #require(DayPanchang(date, in: AppData.dataset)).sunrise
    }

    private func dayBefore(_ date: BikramSambatDate) throws -> BikramSambatDate {
        let gregorian = try #require(GregorianDate(date, in: AppData.dataset))
        let previous = try #require(gregorian.advanced(byDays: -1))
        return try #require(BikramSambatDate(previous, in: AppData.dataset))
    }

    private func zone(_ identifier: String) throws -> TimeZone {
        try #require(TimeZone(identifier: identifier))
    }

    @Test func atMidnightTheTithiFollowsTheDate() throws {
        let beforeDawn = try sunrise(poush1).addingTimeInterval(-3600)
        #expect(NewDayStart.midnight.panchang(now: beforeDawn, timeZone: .nepal)?.date == poush1)
    }

    @Test func atSunriseTheHoursBeforeDawnKeepYesterdaysTithi() throws {
        let sunrise = try sunrise(poush1)
        let yesterday = try dayBefore(poush1)
        #expect(NewDayStart.sunrise.panchang(now: sunrise.addingTimeInterval(-3600), timeZone: .nepal)?.date == yesterday)
        #expect(NewDayStart.sunrise.panchang(now: sunrise, timeZone: .nepal)?.date == poush1)
        #expect(NewDayStart.sunrise.panchang(now: sunrise.addingTimeInterval(3600), timeZone: .nepal)?.date == poush1)
    }

    /// Sydney's day starts hours before Kathmandu's sunrise, so its mornings keep yesterday's tithi.
    @Test func eastOfNepalTheMorningWaitsForKathmanduSunrise() throws {
        let sydney = try zone("Australia/Sydney")
        let beforeDawn = try sunrise(poush1).addingTimeInterval(-3600)
        #expect(BikramSambatDate.today(now: beforeDawn, timeZone: sydney, in: AppData.dataset) == poush1)
        #expect(NewDayStart.sunrise.panchang(now: beforeDawn, timeZone: sydney)?.date == (try dayBefore(poush1)))
        #expect(NewDayStart.midnight.panchang(now: beforeDawn, timeZone: sydney)?.date == poush1)
    }

    /// New York's day starts after Kathmandu's sunrise has passed, so the setting changes nothing.
    @Test func westOfNepalBothSettingsAgree() throws {
        let newYork = try zone("America/New_York")
        let evening = try sunrise(poush1).addingTimeInterval(3600)
        let yesterday = try dayBefore(poush1)
        #expect(NewDayStart.sunrise.panchang(now: evening, timeZone: newYork)?.date == yesterday)
        #expect(NewDayStart.midnight.panchang(now: evening, timeZone: newYork)?.date == yesterday)
    }

    @Test func beforeDawnOnTheFirstSupportedDayThereIsNoYesterdayToKeep() throws {
        let first = BikramSambatDate(year: AppData.dataset.supportedRange.lowerBound, month: 1, day: 1)
        let beforeDawn = try sunrise(first).addingTimeInterval(-3600)
        #expect(NewDayStart.sunrise.panchang(now: beforeDawn, timeZone: .nepal)?.date == first)
    }

    /// The popover passes the day its clock chose, which in a preview is far from the wall clock.
    @Test func aGivenDayKeepsItsOwnTithiOnceItsSunriseHasPassed() throws {
        let later = try TestDates.utc(2027, 6, 1, 6, 0)
        #expect(NewDayStart.midnight.panchang(for: poush1, now: later)?.date == poush1)
        #expect(NewDayStart.sunrise.panchang(for: poush1, now: later)?.date == poush1)
        let beforeDawn = try sunrise(poush1).addingTimeInterval(-3600)
        #expect(NewDayStart.sunrise.panchang(for: poush1, now: beforeDawn)?.date == (try dayBefore(poush1)))
    }

    @Test func theNextSunriseIsTodaysUntilItPasses() throws {
        let today = try sunrise(poush1)
        let tomorrow = try sunrise(BikramSambatDate(year: 2083, month: 9, day: 2))
        #expect(NewDayStart.nextSunrise(after: today.addingTimeInterval(-60)) == today)
        #expect(NewDayStart.nextSunrise(after: today) == tomorrow)
        #expect(NewDayStart.nextSunrise(after: today.addingTimeInterval(3600)) == tomorrow)
    }

    @Test func outsideTheSupportedRangeThereIsNoPanchang() throws {
        let far = try TestDates.utc(2100, 1, 1, 6, 0)
        #expect(NewDayStart.sunrise.panchang(now: far, timeZone: .nepal) == nil)
        #expect(NewDayStart.nextSunrise(after: far) == nil)
        #expect(NewDayStart.midnight.panchang(for: BikramSambatDate(year: 2100, month: 1, day: 1), now: far) == nil)
    }

    @Test func theSunriseScheduleStartsNowThenStepsSunriseBySunrise() throws {
        let start = try sunrise(poush1).addingTimeInterval(-60)
        let entries = Array(SunriseSchedule().entries(from: start, mode: .normal).prefix(3))
        #expect(entries == [
            start,
            try sunrise(poush1),
            try sunrise(BikramSambatDate(year: 2083, month: 9, day: 2)),
        ])
    }

    @Test func theMenuBarMoonFollowsTheSetting() throws {
        let beforeDawn = try sunrise(poush1).addingTimeInterval(-3600)
        let menuBar = MenuBarModel(now: beforeDawn, refreshes: false, schedulesMidnightFire: false)
        menuBar.showsMoonPhase = true
        let today = try #require(DayPanchang(poush1, in: AppData.dataset)).tithi
        let yesterday = try #require(DayPanchang(try dayBefore(poush1), in: AppData.dataset)).tithi
        #expect(menuBar.moonPhase(newDayStart: .midnight) == MoonPhaseGlyph.symbol(for: today))
        #expect(menuBar.moonPhase(newDayStart: .sunrise) == MoonPhaseGlyph.symbol(for: yesterday))
        let spoken = menuBar.spokenTitle(settings: DisplaySettings(digits: .latin, monthNames: .transliterated), newDayStart: .sunrise)
        #expect(spoken.contains(yesterday.fullName(style: .transliterated)))
    }
}
