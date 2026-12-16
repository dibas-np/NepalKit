// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppKit
import Foundation
import NepalKitCore
import Testing
@testable import NepalKit

@MainActor
struct DateMathTests {
    private let latin = DisplaySettings(digits: .latin, monthNames: .transliterated)
    private let mangsir29 = BikramSambatDate(year: 2083, month: 8, day: 29)
    private let newYear2084 = BikramSambatDate(year: 2084, month: 1, day: 1)

    /// The design's example: Mangsir 29, 2083 to Baisakh 1, 2084 is 120 days.
    @Test func daysBetweenTwoDates() {
        #expect(DateMath.days(from: mangsir29, to: newYear2084) == 120)
        #expect(DateMath.days(from: newYear2084, to: mangsir29) == -120)
        #expect(DateMath.days(from: mangsir29, to: BikramSambatDate(year: 2090, month: 1, day: 1)) == nil)
    }

    @Test func addingDaysCrossesMonthsAndYears() {
        #expect(DateMath.adding(120, to: mangsir29) == newYear2084)
        #expect(DateMath.adding(-120, to: newYear2084) == mangsir29)
        #expect(DateMath.adding(100_000, to: mangsir29) == nil)
    }

    @Test func ageCountsBikramSambatMonths() {
        let born = BikramSambatDate(year: 2050, month: 9, day: 15)
        #expect(DateMath.age(born: born, on: BikramSambatDate(year: 2083, month: 9, day: 15)) == BikramSambatAge(years: 33, months: 0, days: 0))
        let age = DateMath.age(born: born, on: BikramSambatDate(year: 2083, month: 9, day: 10))
        #expect(age?.years == 32 && age?.months == 11)
        #expect(age.map { (24...30).contains($0.days) } == true)
        #expect(DateMath.age(born: BikramSambatDate(year: 2050, month: 1, day: 20), on: BikramSambatDate(year: 2083, month: 1, day: 5))?.months == 11)
        #expect(DateMath.age(born: newYear2084, on: mangsir29) == nil)
    }

    @Test func theModelGivesAnAnswerForEachMode() {
        let model = DateMathModel(today: mangsir29)
        #expect(model.to == newYear2084)
        #expect(model.result(settings: latin)?.headline == "120 days")
        #expect(model.result(settings: latin)?.detail == "17 weeks and 1 day")
        model.mode = .addDays
        model.offset = 1
        #expect(model.result(settings: latin)?.headline == "1 Poush 2083")
        model.mode = .age
        model.from = BikramSambatDate(year: 2050, month: 9, day: 15)
        model.to = BikramSambatDate(year: 2083, month: 9, day: 15)
        #expect(model.result(settings: latin)?.headline == "33 years, 0 months, 0 days")
        model.to = BikramSambatDate(year: 2049, month: 1, day: 1)
        #expect(model.result(settings: latin) == nil)
        model.resetFromToToday()
        #expect(model.from == mangsir29)
        #expect(DateMathModel.Mode.allCases.map(\.title) == ["Between", "Add Days", "Age in BS"])
        #expect(DateMathModel.Mode.allCases.map(\.id) == DateMathModel.Mode.allCases)
        #expect(Strings.dayCount(1, digits: .latin) == "1 day")
    }

    @Test func theLastYearHasNoNextNewYearToCountTo() {
        let model = DateMathModel(today: BikramSambatDate(year: 2084, month: 5, day: 1))
        #expect(model.to == BikramSambatDate(year: 2084, month: 5, day: 1))
    }

    @Test func theConverterCopiesBothDatesInEitherLanguage() throws {
        let model = ConverterModel(now: try TestDates.utc(2027, 1, 15, 6, 0))
        model.setDirection(.adToBS)
        #expect(model.pair?.bikramSambat == BikramSambatDate(year: 2083, month: 10, day: 1))
        #expect(model.copyText(nepali: false) == "1 Magh 2083 · 15 January 2027")
        #expect(model.copyText(nepali: true) == "१ माघ २०८३ · १५ January २०२७")
        let board = NSPasteboard.withUniqueName()
        model.copy(nepali: false, to: board)
        #expect(board.string(forType: .string) == "1 Magh 2083 · 15 January 2027")
        #expect(model.calendarEvent(settings: latin)?.date == GregorianDate(year: 2027, month: 1, day: 15))
    }
}
