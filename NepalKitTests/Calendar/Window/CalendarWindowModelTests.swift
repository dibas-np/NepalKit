// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import Testing
@testable import NepalKit

@MainActor
struct CalendarWindowModelTests {
    private let latin = DisplaySettings(digits: .latin, monthNames: .transliterated)
    private let devanagari = DisplaySettings(digits: .devanagari, monthNames: .nepali)

    private static let kartik = { (day: Int) in BikramSambatDate(year: 2083, month: 7, day: day) }

    /// Kartik 2083 with three festivals on two days and one nationwide holiday.
    private func model() throws -> CalendarWindowModel {
        let festivals = FestivalCalendar(years: [2083], entries: [
            Self.kartik(4): [Festival(nepali: "क", english: "First")],
            Self.kartik(9): [
                Festival(nepali: "ख", english: "Second"),
                Festival(nepali: "ग", english: "Third"),
                Festival(nepali: "घ", english: "Fourth"),
            ],
        ])
        let holidays = PublicHolidayCalendar(years: [2083], entries: [
            Self.kartik(4): [PublicHoliday(scope: .nationwide, nepali: "क")],
            Self.kartik(5): [PublicHoliday(scope: .newarCommunity, nepali: "ङ")],
        ])
        return CalendarWindowModel(grid: try MonthGridModel.kartik2083(festivals: festivals, holidays: holidays))
    }

    @Test func opensOnTodayWithTheInspectorShowing() throws {
        let model = try model()
        #expect(model.selected?.bikramSambat == Self.kartik(1))
        #expect(model.selected?.isToday == true)
        #expect(model.showsInspector)
    }

    @Test func countsTheShownMonthsFestivalsAndNationwideHolidays() throws {
        let model = try model()
        #expect(model.festivalCount == 4)
        #expect(model.holidayCount == 1)
    }

    @Test func aCellShowsThreeChipsAndCountsTheRest() throws {
        let model = try model()
        let busy = try model.grid.shownDay(9)
        let chips = model.chips(for: busy, settings: latin)
        #expect(chips.shown.map(\.title) == ["Second", "Third", "Fourth"])
        #expect(chips.more == 0)

        let holiday = try model.grid.shownDay(4)
        let both = model.chips(for: holiday, settings: devanagari)
        #expect(both.shown == [
            CalendarChip(title: "क", kind: .festival, item: .festival(Festival(nepali: "क", english: "First"))),
            CalendarChip(title: "सार्वजनिक बिदा", kind: .publicHoliday, item: .publicHoliday),
        ])
    }

    @Test func theSidebarFiltersHideChipsAndTheHolidayColour() throws {
        let model = try model()
        let holiday = try model.grid.shownDay(4)
        #expect(model.marksAsHoliday(holiday))

        model.showsFestivals = false
        #expect(model.chips(for: holiday, settings: latin).shown.map(\.kind) == [.publicHoliday])

        model.showsHolidays = false
        #expect(model.chips(for: holiday, settings: latin).shown.isEmpty)
        #expect(!model.marksAsHoliday(holiday))
    }

    @Test func theFirstOfAMonthSaysTheMonthBegins() throws {
        let model = try model()
        let first = try model.grid.shownDay(1)
        #expect(model.chips(for: first, settings: latin).shown == [CalendarChip(title: "Kartik begins", kind: .monthStart)])
        model.showsFestivals = false
        model.showsHolidays = false
        #expect(model.chips(for: first, settings: devanagari).shown == [CalendarChip(title: "कात्तिक begins", kind: .monthStart)])
    }

    @Test func eachKindTakesItsSystemColour() {
        #expect(ObservanceKind.monthStart.color == .indigo)
        #expect(ObservanceKind.festival.color == .orange)
        #expect(ObservanceKind.publicHoliday.color == .red)
    }

    @Test func saturdaysStayRedWhateverTheFilter() throws {
        let model = try model()
        model.showsHolidays = false
        let saturday = try #require(model.grid.shownDays.first { $0.isWeeklyHoliday })
        #expect(model.marksAsHoliday(saturday))
    }

    @Test func theFiltersAreRememberedWithAStore() throws {
        let scratch = ScratchDefaults()
        let store = SettingsStore(defaults: try scratch.make())
        let model = CalendarWindowModel(grid: try MonthGridModel.kartik2083(), store: store)
        #expect(model.showsFestivals && model.showsHolidays)

        model.showsFestivals = false
        model.showsHolidays = false

        let reopened = CalendarWindowModel(grid: try MonthGridModel.kartik2083(), store: store)
        #expect(!reopened.showsFestivals && !reopened.showsHolidays)
    }

    @Test func overflowBeyondThreeChipsIsCounted() throws {
        let model = try model()
        let busy = try model.grid.shownDay(9)
        let crowded = MonthGridDay(
            bikramSambat: busy.bikramSambat, gregorian: busy.gregorian, weekday: busy.weekday,
            isToday: false, isInShownMonth: true,
            festivals: busy.festivals + [Festival(nepali: "च", english: "Fifth")], holidayScopes: [.nationwide]
        )
        let chips = model.chips(for: crowded, settings: latin)
        #expect(chips.shown.count == CalendarWindowModel.chipLimit)
        #expect(chips.more == 2)
        #expect(Strings.moreChips(chips.more, digits: .devanagari) == "+२ more")
    }

    @Test func selectionSurvivesPagingAndTodayReturnsToIt() throws {
        let model = try model()
        let ninth = try model.grid.shownDay(9)
        model.select(ninth)
        model.grid.showNextMonth()
        #expect(model.selected == ninth)
        #expect(!model.isSelected(try model.grid.shownDay(9)))

        model.showToday(now: try TestDates.utc(2026, 10, 18, 6, 0))
        #expect(model.selected?.bikramSambat == Self.kartik(1))
    }

    @Test func midnightMovesASelectionThatWasOnToday() throws {
        let model = try model()
        model.refreshToday(now: try TestDates.utc(2026, 10, 18, 18, 30))
        #expect(model.selected?.bikramSambat == Self.kartik(2))

        model.select(try model.grid.shownDay(9))
        model.refreshToday(now: try TestDates.utc(2026, 10, 19, 18, 30))
        #expect(model.selected?.bikramSambat == Self.kartik(9))
    }

    @Test func atTheMonthsEndTodayAndItsSelectionMoveIntoTheNextMonth() throws {
        let model = try model()
        // Mangsir 1 begins at 18:15 UTC on 16 November.
        model.refreshToday(now: try TestDates.utc(2026, 11, 16, 18, 30))
        #expect(model.grid.shown == MonthGridMonth(year: 2083, month: 8))
        #expect(model.selected?.bikramSambat == BikramSambatDate(year: 2083, month: 8, day: 1))
        #expect(model.selected?.isToday == true)
    }

    @Test func aDifferentSelectionKeepsTheMonthWhenTodayLeavesIt() throws {
        let model = try model()
        model.select(try model.grid.shownDay(9))
        model.refreshToday(now: try TestDates.utc(2026, 11, 16, 18, 30))
        #expect(model.grid.shown == MonthGridMonth(year: 2083, month: 7))
        #expect(model.selected?.bikramSambat == Self.kartik(9))
    }

    @Test func aFirstOpenDaysLaterStartsOnTheNewToday() throws {
        let model = try model()
        model.refreshToday(now: try TestDates.utc(2026, 12, 15, 6, 0))
        #expect(model.grid.shown == MonthGridMonth(year: 2083, month: 8))
        #expect(model.selected?.bikramSambat == BikramSambatDate(year: 2083, month: 8, day: 29))
    }

    @Test func gregorianLabelsNameTheMonthWhereOneStarts() throws {
        let model = try model()
        let first = try model.grid.shownDay(1)
        #expect(model.gregorianLabel(for: first, settings: latin) == "Oct 18")
        #expect(model.gregorianLabel(for: try model.grid.shownDay(2), settings: devanagari) == "१९")
        let november = try #require(model.grid.shownDays.first { $0.gregorian.day == 1 })
        #expect(model.gregorianLabel(for: november, settings: latin) == "Nov 1")
    }

    @Test func todayInNepalReadsInNepalTime() throws {
        // 18:30 UTC is 00:15 the next day in Nepal.
        let today = try #require(CalendarWindowModel.todayInNepal(now: try TestDates.utc(2026, 10, 18, 18, 30), settings: latin))
        #expect(today.date == "2 Kartik 2083")
        #expect(today.detail == "Monday · 19 October 2026 · 00:15 Nepal Time")
    }
}
