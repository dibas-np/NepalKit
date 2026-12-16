// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppKit
import NepalKitCore
import Testing
@testable import NepalKit

@MainActor
struct TodayOverviewTests {
    private let latin = DisplaySettings(digits: .latin, monthNames: .transliterated)
    private let nepali = DisplaySettings(digits: .devanagari, monthNames: .nepali)
    private let mangsir29 = BikramSambatDate(year: 2083, month: 8, day: 29)

    @Test func theCardNamesTheDayAndItsYearAndGregorianDate() throws {
        let overview = try #require(TodayOverview(mangsir29, settings: latin))
        #expect(overview.title(settings: latin) == "29 Mangsir")
        #expect(overview.subtitle(settings: latin) == "2083 BS · 15 December 2026")
        #expect(overview.title(settings: nepali) == "२९ मंसिर")
    }

    @Test func theTithiTileSaysWaxingOrWaningWithTheLunarMonth() throws {
        let overview = try #require(TodayOverview(mangsir29, settings: latin))
        #expect(overview.tithiDetail(settings: latin) == "Mangsir · waxing")
        let gaiJatra = try #require(TodayOverview(BikramSambatDate(year: 2083, month: 5, day: 13), settings: nepali))
        #expect(gaiJatra.tithiDetail(settings: nepali) == "भदौ · waning")
    }

    @Test func theTithiCanComeFromTheDayBeforeWhileTheDateStays() throws {
        let yesterday = DayPanchang(BikramSambatDate(year: 2083, month: 8, day: 28), in: AppData.dataset)
        let overview = try #require(TodayOverview(mangsir29, settings: latin, panchang: yesterday))
        #expect(overview.date == mangsir29)
        #expect(overview.panchang?.date == BikramSambatDate(year: 2083, month: 8, day: 28))
    }

    @Test func comingUpListsTheNextMonthStartAndHolidaysOnePerDay() throws {
        let items = try #require(TodayOverview(mangsir29, settings: latin)).comingUp(settings: latin)
        #expect(items.map(\.title) == ["Poush begins", "Udhauli, Yomari Punhi, Jyapu Diwas", "Christmas"])
        #expect(items.map(\.kind) == [.monthStart, .publicHoliday, .publicHoliday])
        #expect(items.map(\.daysAway) == [1, 9, 10])
        #expect(items.map { TodayOverview.itemDetail($0, settings: latin) }
            == ["Tomorrow · Wed 16 Dec", "Public holiday · Thu 24 Dec", "Public holiday · Fri 25 Dec"])
    }

    @Test func aFestivalThatIsNotAHolidaySaysFestivalAndNationalDaysAreLeftOut() throws {
        // Bhanu Jayanti (Ashar 29) is a festival; National Paddy Day (Ashar 15) is a national day only.
        let items = try #require(TodayOverview(BikramSambatDate(year: 2083, month: 3, day: 10), settings: latin)).comingUp(settings: latin)
        #expect(!items.map(\.title).contains("National Paddy Day"))
        let bhanu = try #require(items.first { $0.title == "Bhanu Jayanti" })
        #expect(bhanu.kind == .festival)
        #expect(TodayOverview.itemDetail(bhanu, settings: latin).hasPrefix("Festival · "))
    }

    @Test func aYearWithoutFestivalDataStillShowsMonthStarts() throws {
        let items = try #require(TodayOverview(BikramSambatDate(year: 2082, month: 1, day: 10), settings: latin)).comingUp(settings: latin)
        #expect(items.count == TodayOverview.comingUpCount)
        #expect(items.allSatisfy { $0.kind == .monthStart })
        #expect(items.first?.title == "Jestha begins")
    }

    @Test func theListStopsAtTheEndOfTheSupportedRange() throws {
        let items = try #require(TodayOverview(BikramSambatDate(year: 2084, month: 12, day: 20), settings: latin)).comingUp(settings: latin)
        #expect(items.isEmpty)
    }

    @Test func atNightTheCardCountsDownToTheNextDate() throws {
        // 15:56 UTC is 21:41 in Nepal on Mangsir 29.
        let night = TodayOverview.nightCountdown(
            now: try TestDates.utc(2026, 12, 15, 15, 56), timeZone: .nepal, today: mangsir29, settings: latin
        )
        #expect(night == "Poush begins at midnight · in 2 h 19 m")
        let lateNight = TodayOverview.nightCountdown(
            now: try TestDates.utc(2026, 12, 14, 18, 0), timeZone: .nepal,
            today: BikramSambatDate(year: 2083, month: 8, day: 28), settings: nepali
        )
        #expect(lateNight == "२९ मंसिर begins at midnight · in १५ m")
    }

    @Test func atNightTheFestivalStaysAboveTheCountdown() throws {
        let laxmiPuja = try #require(TodayOverview(BikramSambatDate(year: 2083, month: 7, day: 22), settings: latin))
        let footnote = laxmiPuja.cardFootnote(countdown: "Countdown", settings: latin)
        #expect(footnote?.hasSuffix("\nCountdown") == true)
        #expect(footnote?.contains("Laxmi Puja") == true)
        let plain = try #require(TodayOverview(mangsir29, settings: latin))
        #expect(plain.cardFootnote(countdown: "Countdown", settings: latin) == "Countdown")
        #expect(plain.cardFootnote(countdown: nil, settings: latin) == nil)
    }

    @Test func voiceOverHearsLatinDigits() throws {
        let overview = try #require(TodayOverview(mangsir29, settings: nepali))
        let item = try #require(overview.comingUp(settings: nepali).first)
        #expect(TodayOverview.itemDetail(item, settings: nepali) == "Tomorrow · बुध १६ Dec")
        let spoken = TodayOverview.spokenItem(item, monthNames: .nepali)
        #expect(spoken.allSatisfy { !TestDates.devanagariDigits.contains($0) })
        #expect(spoken.hasSuffix("1 day"))
        let sun = try #require(overview.spokenSunTimes(monthNames: .nepali))
        #expect(sun.hasPrefix("Kathmandu sunrise 06:"))
    }

    @Test func beforeSixInTheEveningThereIsNoCountdown() throws {
        // 12:00 UTC is 17:45 in Nepal.
        #expect(TodayOverview.nightCountdown(
            now: try TestDates.utc(2026, 12, 15, 12, 0), timeZone: .nepal, today: mangsir29, settings: latin
        ) == nil)
    }

    @Test func theCaptionSaysNightAndWhereTodayIs() {
        #expect(Strings.todayCaption(weekday: "Tuesday", isNight: false, inNepal: true) == "Tuesday · Today in Nepal")
        #expect(Strings.todayCaption(weekday: "Tuesday", isNight: true, inNepal: true) == "Tuesday night in Nepal")
        #expect(Strings.todayCaption(weekday: "Tuesday", isNight: false, inNepal: false) == "Tuesday · Today")
        #expect(Strings.todayCaption(weekday: nil, isNight: false, inNepal: true) == "Today in Nepal")
        #expect(Strings.daysAway(1, digits: .latin) == "1 day")
        #expect(Strings.daysAway(10, digits: .devanagari) == "१० days")
    }

    @Test func copyPutsTodaysFullDateOnThePasteboard() throws {
        let pasteboard = NSPasteboard(name: NSPasteboard.Name("NepalKitTests-\(UUID().uuidString)"))
        defer { pasteboard.releaseGlobally() }
        try #require(TodayOverview(mangsir29, settings: latin)).copy(settings: nepali, to: pasteboard)
        #expect(pasteboard.string(forType: .string) == "२९ मंसिर २०८३")
    }
}
