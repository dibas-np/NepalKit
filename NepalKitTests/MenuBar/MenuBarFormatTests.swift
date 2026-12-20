// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import Testing
import NepalKitCore
@testable import NepalKit

struct MenuBarFormatTests {
    private static let latin = DisplaySettings(digits: .latin, monthNames: .transliterated)
    private static let devanagari = DisplaySettings(digits: .devanagari, monthNames: .nepali)
    private static let everything = MenuBarFormat(showsWeekday: true, showsYear: true, showsTime: true)

    private static func utc(_ day: Int, _ hour: Int, _ minute: Int, _ second: Int) throws -> Date {
        try TestDates.utc(2026, 9, day, hour, minute, second)
    }

    private func title(_ now: Date, _ format: MenuBarFormat, _ settings: DisplaySettings = latin) -> String? {
        formatMenuBarTitle(now: now, format: format, settings: settings, in: .v2)
    }

    @Test func standardIsEveryOptionOff() {
        #expect(MenuBarFormat.standard == MenuBarFormat(
            showsWeekday: false, showsYear: false, showsTime: false, usesTwentyFourHourClock: false, showsSeconds: false
        ))
    }

    @Test func standardFormatIsTheShortDate() throws {
        let now = try Self.utc(27, 5, 12, 7)
        #expect(title(now, .standard) == "11 Ashoj")
        #expect(title(now, .standard, Self.devanagari) == "११ असोज")
    }

    @Test func everyPartInOrderLatinTransliterated() throws {
        #expect(title(try Self.utc(27, 5, 12, 7), Self.everything) == "Sun 11 Ashoj 2083 10:57")
    }

    @Test func everyPartInOrderDevanagariNepali() throws {
        #expect(title(try Self.utc(27, 5, 12, 7), Self.everything, Self.devanagari) == "आइत ११ असोज २०८३ १०:५७")
    }

    @Test func mixedScripts() throws {
        let now = try Self.utc(27, 5, 12, 7)
        let latinNepali = DisplaySettings(digits: .latin, monthNames: .nepali)
        let devanagariTransliterated = DisplaySettings(digits: .devanagari, monthNames: .transliterated)
        #expect(title(now, Self.everything, latinNepali) == "आइत 11 असोज 2083 10:57")
        #expect(title(now, Self.everything, devanagariTransliterated) == "Sun ११ Ashoj २०८३ १०:५७")
    }

    @Test func eachOptionAlone() throws {
        let now = try Self.utc(27, 5, 12, 7)
        #expect(title(now, MenuBarFormat(showsWeekday: true)) == "Sun 11 Ashoj")
        #expect(title(now, MenuBarFormat(showsYear: true)) == "11 Ashoj 2083")
        #expect(title(now, MenuBarFormat(showsTime: true)) == "11 Ashoj 10:57")
    }

    @Test func clockSubOptionsNeedTheTime() throws {
        let now = try Self.utc(27, 5, 12, 7)
        #expect(title(now, MenuBarFormat(usesTwentyFourHourClock: true, showsSeconds: true)) == "11 Ashoj")
    }

    @Test func twelveAndTwentyFourHourClocks() throws {
        let evening = try Self.utc(27, 17, 12, 7)
        #expect(title(evening, MenuBarFormat(showsTime: true)) == "11 Ashoj 10:57")
        #expect(title(evening, MenuBarFormat(showsTime: true, usesTwentyFourHourClock: true)) == "11 Ashoj 22:57")
        #expect(title(evening, MenuBarFormat(showsTime: true, usesTwentyFourHourClock: true, showsSeconds: true)) == "11 Ashoj 22:57:07")
        #expect(title(evening, MenuBarFormat(showsTime: true, showsSeconds: true), Self.devanagari) == "११ असोज १०:५७:०७")
    }

    @Test func twelveHourClockHasNoLeadingZeroAndTwentyFourHourDoes() throws {
        let morning = try Self.utc(27, 3, 20, 0)
        #expect(title(morning, MenuBarFormat(showsTime: true)) == "11 Ashoj 9:05")
        #expect(title(morning, MenuBarFormat(showsTime: true, usesTwentyFourHourClock: true)) == "11 Ashoj 09:05")
    }

    @Test func everyPartFollowsNepalTimeAcrossMidnight() throws {
        let justAfter = try Self.utc(27, 18, 15, 30)
        #expect(title(justAfter, Self.everything) == "Mon 12 Ashoj 2083 12:00")
        #expect(title(justAfter, MenuBarFormat(showsTime: true, usesTwentyFourHourClock: true, showsSeconds: true)) == "12 Ashoj 00:00:30")

        let justBefore = try Self.utc(27, 18, 14, 30)
        #expect(title(justBefore, Self.everything) == "Sun 11 Ashoj 2083 11:59")
    }

    @Test func beyondTheSupportedRangeThereIsNoTitle() throws {
        let beyond = try TestDates.utc(2028, 7, 25, 0, 0)
        #expect(title(beyond, Self.everything) == nil)
        #expect(SpokenDate.menuBarDate(now: beyond, format: Self.everything, monthNames: .transliterated, in: .v2) == nil)
    }

    @Test func spokenFormUsesFullWeekdayLatinDigitsAndAlwaysTheYear() throws {
        let now = try Self.utc(27, 5, 12, 7)
        let spoken = { (format: MenuBarFormat, names: MonthNameStyle) in
            SpokenDate.menuBarDate(now: now, format: format, monthNames: names, in: .v2)
        }
        #expect(spoken(.standard, .transliterated) == "11 Ashoj 2083")
        #expect(spoken(Self.everything, .transliterated) == "Sunday, 11 Ashoj 2083, 10:57 AM")
        #expect(spoken(MenuBarFormat(showsWeekday: true, showsTime: true, showsSeconds: true), .nepali) == "आइत, 11 असोज 2083, 10:57:07 AM")
        #expect(spoken(MenuBarFormat(showsTime: true, usesTwentyFourHourClock: true), .transliterated) == "11 Ashoj 2083, 10:57")
    }

    @Test func spokenFormFollowsNepalTimeAcrossMidnight() throws {
        let spoken = SpokenDate.menuBarDate(now: try Self.utc(27, 18, 15, 30), format: Self.everything, monthNames: .transliterated, in: .v2)
        #expect(spoken == "Monday, 12 Ashoj 2083, 12:00 AM")
    }

    @Test func spokenTwelveHourTimeSaysWhichHalfOfTheDay() throws {
        let time = MenuBarFormat(showsTime: true)
        #expect(SpokenDate.menuBarDate(now: try Self.utc(27, 6, 12, 0), format: time, monthNames: .transliterated, in: .v2)
            == "11 Ashoj 2083, 11:57 AM")
        #expect(SpokenDate.menuBarDate(now: try Self.utc(27, 6, 15, 0), format: time, monthNames: .transliterated, in: .v2)
            == "11 Ashoj 2083, 12:00 PM")
        let shown = DigitScript.latin.formatTime(try Self.utc(27, 6, 15, 0), twentyFourHour: false, showsSeconds: false)
        #expect(shown == "12:00")
    }

    @Test func menuBarTitleReadsEveryPartInTheGivenZone() throws {
        let now = try TestDates.utc(2026, 9, 26, 23, 30)
        let newYork = try #require(TimeZone(identifier: "America/New_York"))
        #expect(formatMenuBarTitle(now: now, format: Self.everything, settings: Self.latin, in: .v2) == "Sun 11 Ashoj 2083 5:15")
        #expect(formatMenuBarTitle(now: now, timeZone: newYork, format: Self.everything, settings: Self.latin, in: .v2)
            == "Sat 10 Ashoj 2083 7:30")
        #expect(SpokenDate.menuBarDate(
            now: now, timeZone: newYork, format: Self.everything, monthNames: .transliterated, in: .v2
        ) == "Saturday, 10 Ashoj 2083, 7:30 PM")
    }

    @Test func dayAndTimeIsTheDayNumberAndTheClock() throws {
        let now = try Self.utc(27, 5, 12, 7)
        let format = MenuBarFormat(style: .dayAndTime, showsWeekday: true, showsYear: true, usesTwentyFourHourClock: true)
        #expect(title(now, format) == "11 · 10:57")
        #expect(title(now, format, Self.devanagari) == "११ · १०:५७")
    }

    @Test func compactIsNumbersWithNepalTimeNamed() throws {
        let now = try Self.utc(27, 5, 12, 7)
        let format = MenuBarFormat(style: .compact)
        #expect(title(now, format) == "11/06 · NPT 10:57")
        #expect(title(now, format, Self.devanagari) == "११/०६ · NPT १०:५७")
        let newYork = try #require(TimeZone(identifier: "America/New_York"))
        #expect(formatMenuBarTitle(now: now, timeZone: newYork, format: format, settings: Self.latin, in: .v2) == "11/06 · 1:12")
    }

    @Test func dayOnlyIsTheDayNumber() throws {
        let now = try Self.utc(27, 5, 12, 7)
        #expect(title(now, MenuBarFormat(style: .dayOnly, showsTime: true)) == "11")
        #expect(title(now, MenuBarFormat(style: .dayOnly), Self.devanagari) == "११")
    }

    @Test func onlyTheDateStyleUsesTheTimeSetting() {
        #expect(!MenuBarFormat(style: .date).showsClock)
        #expect(MenuBarFormat(style: .date, showsTime: true).showsClock)
        #expect(MenuBarFormat(style: .dayAndTime).showsClock)
        #expect(MenuBarFormat(style: .compact).showsClock)
        #expect(!MenuBarFormat(style: .dayOnly, showsTime: true).showsClock)
    }

    @Test func otherStylesSpeakTheFullDate() throws {
        let now = try Self.utc(27, 5, 12, 7)
        let spoken = SpokenDate.menuBarDate(
            now: now, format: MenuBarFormat(style: .dayAndTime, showsWeekday: true, usesTwentyFourHourClock: true),
            monthNames: .transliterated, in: .v2
        )
        #expect(spoken == "11 Ashoj 2083, 10:57")
    }

    @Test(arguments: [
        (30, Symbols.newMoon), (1, .newMoon), (2, .waxingCrescent), (6, .waxingCrescent), (7, .firstQuarter),
        (8, .firstQuarter), (9, .waxingGibbous), (13, .waxingGibbous), (14, .fullMoon), (15, .fullMoon),
        (16, .fullMoon), (17, .waningGibbous), (21, .waningGibbous), (22, .lastQuarter), (23, .lastQuarter),
        (24, .waningCrescent), (29, .waningCrescent),
    ])
    func theMoonGlyphFollowsTheTithi(number: Int, symbol: Symbols) throws {
        #expect(MoonPhaseGlyph.symbol(for: try #require(Tithi(number: number))) == symbol)
    }
}
