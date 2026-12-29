// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import Testing
@testable import NepalKit

@MainActor
struct CalendarViewModeTests {
    private let latin = DisplaySettings(digits: .latin, monthNames: .transliterated)

    private func model() throws -> CalendarWindowModel {
        CalendarWindowModel(grid: try MonthGridModel.kartik2083())
    }

    @Test func theFourViewsAreDayWeekMonthAndYear() {
        #expect(CalendarViewMode.allCases.map(\.title) == ["Day", "Week", "Month", "Year"])
        #expect(CalendarViewMode.allCases.map(\.id) == CalendarViewMode.allCases)
    }

    @Test func theWeekIsTheGridRowWithTheShownDay() throws {
        let model = try model()
        #expect(model.shownDay?.bikramSambat == BikramSambatDate(year: 2083, month: 7, day: 1))
        #expect(model.shownWeek.map(\.bikramSambat.day) == Array(1 ... 7))
        model.select(try model.grid.shownDay(10))
        #expect(model.shownWeek.map(\.bikramSambat.day) == Array(8 ... 14))
    }

    @Test func steppingADayOrAWeekCrossesIntoTheNextMonth() throws {
        let model = try model()
        model.viewMode = .week
        model.select(try model.grid.shownDay(29))
        model.step(1)
        #expect(model.grid.shown == MonthGridMonth(year: 2083, month: 8))
        #expect(model.shownDay?.bikramSambat == BikramSambatDate(year: 2083, month: 8, day: 6))

        model.viewMode = .day
        model.step(-1)
        #expect(model.shownDay?.bikramSambat == BikramSambatDate(year: 2083, month: 8, day: 5))
        #expect(model.canStep(-1) && model.canStep(1))
    }

    @Test func steppingAMonthOrAYearPagesTheGrid() throws {
        let model = try model()
        model.step(1)
        #expect(model.grid.shown == MonthGridMonth(year: 2083, month: 8))
        model.viewMode = .year
        model.step(1)
        #expect(model.grid.shown == MonthGridMonth(year: 2084, month: 8))
        #expect(!model.canStep(1))
        #expect(model.canStep(-1))
        model.step(1)
        #expect(model.grid.shown == MonthGridMonth(year: 2084, month: 12))
    }

    @Test func pagingAMonthOrAYearMovesTheSelectedDay() throws {
        let model = try model()
        model.select(try model.grid.shownDay(10))
        model.step(1)
        #expect(model.selected?.bikramSambat == BikramSambatDate(year: 2083, month: 8, day: 10))

        model.viewMode = .year
        model.step(1)
        #expect(model.selected?.bikramSambat == BikramSambatDate(year: 2084, month: 8, day: 10))
        #expect(model.shownWeek.contains { $0.bikramSambat == model.shownDay?.bikramSambat })

        model.open(MonthGridMonth(year: 2083, month: 12))
        #expect(model.selected?.bikramSambat == BikramSambatDate(year: 2083, month: 12, day: 10))
    }

    @Test func pagingToAShorterMonthSelectsItsLastDay() throws {
        let model = try model()
        model.grid.show(MonthGridMonth(year: 2083, month: 2))
        let last = try #require(model.shownDays.last)
        model.select(last)
        while model.shownDays.count >= last.bikramSambat.day { model.step(1) }
        #expect(model.selected?.bikramSambat == model.shownDays.last?.bikramSambat)
    }

    @Test func theRangesEdgesStopTheSteps() throws {
        let model = try model()
        model.grid.show(MonthGridMonth(year: 1975, month: 1))
        model.select(try model.grid.shownDay(1))
        model.viewMode = .day
        #expect(!model.canStep(-1))
        model.viewMode = .month
        #expect(!model.canStep(-1))
        model.grid.show(MonthGridMonth(year: 1900, month: 1))
        #expect(model.grid.shown == MonthGridMonth(year: 1975, month: 1))
    }

    @Test func choosingAMonthInTheYearOpensIt() throws {
        let model = try model()
        model.viewMode = .year
        model.open(MonthGridMonth(year: 2083, month: 12))
        #expect(model.viewMode == .month)
        #expect(model.grid.shown == MonthGridMonth(year: 2083, month: 12))
    }

    @Test func eachViewHasItsOwnTitle() throws {
        let model = try model()
        #expect(model.title(settings: latin) == "Kartik 2083")
        #expect(model.subtitle(settings: latin) == model.grid.gregorianSpan(settings: latin))
        model.viewMode = .day
        #expect(model.title(settings: latin) == "1 Kartik 2083")
        #expect(model.subtitle(settings: latin) == "18 October 2026")
        model.viewMode = .week
        #expect(model.title(settings: latin) == "1 Kartik – 7 Kartik")
        #expect(model.subtitle(settings: latin) == "18 October 2026 – 24 October 2026")
        model.viewMode = .year
        #expect(model.title(settings: latin) == "2083")
        #expect(model.subtitle(settings: latin) == "14 April 2026 – 13 April 2027")
    }

    @Test func theYearHasTwelveMonthsMarkedWithTodayAndObservances() throws {
        let grid = try MonthGridModel.kartik2083()
        let months = grid.yearMonths
        #expect(months.count == 12)
        #expect(months.map(\.days.count).reduce(0, +) == 365)
        let kartik = months[6]
        #expect(kartik.leadingBlanks == 0)
        #expect(kartik.days.first?.isToday == true)
        #expect(kartik.days[3].isPublicHoliday)
        #expect(kartik.days[7].isFestival && !kartik.days[7].isPublicHoliday)
        #expect(!months[5].days[8].isPublicHoliday)
        #expect(kartik.days[6].isWeeklyHoliday && kartik.days[7].isWeeklyHoliday && !kartik.days[5].isWeeklyHoliday)
        #expect(kartik.gregorianStart == GregorianDate(year: 2026, month: 10, day: 18))
        #expect(months.allSatisfy { $0.cells.count == 42 })
        #expect(months[1].cells.prefix(months[1].leadingBlanks).allSatisfy { $0 == nil })
        #expect(months[1].cells[months[1].leadingBlanks]?.day == 1)
    }

    @Test func eachFilterHidesItsOwnMarksInTheYear() throws {
        let model = CalendarWindowModel(grid: try MonthGridModel.kartik2083())
        let kartik = model.grid.yearMonths[6].days
        let (holiday, festival, plain) = (kartik[3], kartik[7], kartik[8])
        #expect(holiday.isFestival, "a day that is both")
        #expect([holiday, festival, plain].map(model.yearMark) == [.publicHoliday, .festival, nil])
        model.showsFestivals = false
        #expect([holiday, festival, plain].map(model.yearMark) == [.publicHoliday, nil, nil])
        model.showsHolidays = false
        #expect([holiday, festival, plain].map(model.yearMark) == [nil, nil, nil])
        model.showsFestivals = true
        #expect([holiday, festival, plain].map(model.yearMark) == [.festival, .festival, nil])
    }

    @Test func dayOfYearAndDaysToTheNewYear() throws {
        let grid = try MonthGridModel.kartik2083()
        #expect(grid.dayOfYear(BikramSambatDate(year: 2083, month: 1, day: 1))?.day == 1)
        let poush1 = BikramSambatDate(year: 2083, month: 9, day: 1)
        let position = try #require(grid.dayOfYear(poush1))
        #expect(position.of == 365)
        #expect(grid.daysToNewYear(from: poush1) == 365 - position.day + 1)
        #expect(grid.dayOfYear(BikramSambatDate(year: 2100, month: 1, day: 1)) == nil)
        #expect(grid.daysToNewYear(from: BikramSambatDate(year: 2083, month: 13, day: 1)) == nil)
    }

    @Test func eventsSitAtTheirTimesAndTheNowLineOnToday() throws {
        let day = GregorianDate(year: 2026, month: 12, day: 16)
        let nine = try TestDates.utc(2026, 12, 16, 9, 0)
        let place = { (start: Date, end: Date) in CalendarTimeLayout.placement(from: start, to: end, on: day, in: .gmt) }
        let morning = try #require(place(nine, nine.addingTimeInterval(5400)))
        #expect(morning.top == 9 * CalendarTimeLayout.hourHeight)
        #expect(morning.height == 1.5 * CalendarTimeLayout.hourHeight)
        let short = try #require(place(nine, nine.addingTimeInterval(60)))
        #expect(short.height == CalendarTimeLayout.minimumEventHeight)
        let overnight = try #require(place(nine.addingTimeInterval(-12 * 3600), nine.addingTimeInterval(-6 * 3600)))
        #expect(overnight.top == 0 && overnight.height == 3 * CalendarTimeLayout.hourHeight)
        #expect(place(nine.addingTimeInterval(86_400), nine.addingTimeInterval(90_000)) == nil)
        #expect(CalendarTimeLayout.nowOffset(nine, on: day, in: .gmt) == 9 * CalendarTimeLayout.hourHeight)
        #expect(CalendarTimeLayout.nowOffset(nine.addingTimeInterval(86_400), on: day, in: .gmt) == nil)
    }

    @Test func theAllDayRowHoldsObservancesAndAllDayEventsOnly() throws {
        let source = FakeCalendarSource()
        let grid = try MonthGridModel.kartik2083()
        let dashami = try grid.shownDay(4)
        let midnight = try #require(CalendarTimeLayout.midnight(dashami.gregorian, in: grid.timeZone))
        source.storedEvents = [
            AppleCalendarEvent(id: "a", title: "Trip", calendarID: "home", color: .blue, start: midnight,
                               end: midnight.addingTimeInterval(86_400), isAllDay: true),
            AppleCalendarEvent(id: "b", title: "Call", calendarID: "home", color: .blue, start: midnight.addingTimeInterval(3600),
                               end: midnight.addingTimeInterval(7200), isAllDay: false),
        ]
        let model = CalendarWindowModel(grid: grid, appleCalendar: AppleCalendarModel(source: source))
        model.loadEvents()
        let titles = model.allDayChips(for: dashami, settings: latin).map(\.title)
        #expect(titles.contains("Trip") && !titles.contains("Call"))
        #expect(titles.first?.contains("Dashami") == true)
    }

    @Test func hoursReadInTwelveHourTime() {
        #expect([0, 9, 12, 15].map { Strings.hourLabel($0, digits: .latin) } == ["12 AM", "9 AM", "12 PM", "3 PM"])
    }
}
