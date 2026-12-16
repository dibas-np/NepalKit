// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import Testing
@testable import NepalKit

@MainActor
struct CalendarSearchTests {
    private let latin = DisplaySettings(digits: .latin, monthNames: .transliterated)
    private let today = BikramSambatDate(year: 2083, month: 9, day: 1)
    private let dashami = BikramSambatDate(year: 2083, month: 7, day: 4)

    private func dates(_ text: String) -> [BikramSambatDate] {
        CalendarSearch.parseDates(CalendarSearch.latinDigits(text), today: today, dataset: AppData.dataset)
    }

    @Test func bikramSambatDatesInEitherScript() {
        #expect(dates("4 Kartik 2083") == [dashami])
        #expect(dates("kart 4") == [dashami])
        #expect(dates("कात्तिक ४ २०८३") == [dashami])
        #expect(dates("Kartik 40").isEmpty)
        #expect(dates("Kartik").isEmpty)
    }

    @Test func gregorianDatesConvert() {
        #expect(dates("21 October 2026") == [dashami])
        #expect(dates("Oct 21") == [dashami])
        #expect(dates("February 30 2026").isEmpty)
        #expect(dates("October").isEmpty)
    }

    @Test func numbersAloneOfferBothCalendarsWhenBothExist() {
        #expect(dates("2083-07-04") == [dashami])
        // BS 2026 is inside the range too, so this reads both ways.
        #expect(dates("2026/10/21").contains(dashami))
        #expect(dates("2026/10/21").count == 2)
        let both = dates("2000-01-01")
        #expect(both.count == 2)
        #expect(dates("4-7-2083").isEmpty)
    }

    @Test func festivalsAreFoundByName() {
        let results = CalendarSearch.results(for: "dashami", today: today, settings: latin)
        #expect(results.contains { $0.date == dashami && $0.title.contains("Dashami") })
        #expect(CalendarSearch.results(for: "  ", today: today, settings: latin).isEmpty)
        #expect(CalendarSearch.results(for: "a", today: today, settings: latin).count <= CalendarSearch.limit)
        let dated = CalendarSearch.results(for: "4 Kartik 2083", today: today, settings: latin)
        #expect(dated.first == CalendarSearchResult(title: "4 Kartik 2083", detail: "21 October 2026", date: dashami))
    }

    @Test func choosingAResultShowsAndSelectsIt() throws {
        let model = CalendarWindowModel(grid: try MonthGridModel.kartik2083())
        model.searchText = "Maghe"
        let result = try #require(model.searchResults(settings: latin).first)
        model.go(to: result.date)
        #expect(model.grid.shown == MonthGridMonth(year: result.date.year, month: result.date.month))
        #expect(model.selected?.bikramSambat == result.date)
    }

    @Test func theSearchAnswersAQuestionFirst() throws {
        let now = try TestDates.utc(2026, 12, 16, 6, 0)
        let model = CalendarWindowModel(grid: try MonthGridModel.kartik2083(), ask: AskModel(timeZone: { .nepal }, now: { now }))
        model.searchText = "days until 1 Magh"
        let results = model.searchResults(settings: latin)
        #expect(results.first?.title == "30 days")
        #expect(Set(results).count == results.count)
        model.searchText = "4 Kartik 2083"
        #expect(model.searchResults(settings: latin).filter { $0.date == BikramSambatDate(year: 2083, month: 7, day: 4) }.count >= 1)
    }
}
