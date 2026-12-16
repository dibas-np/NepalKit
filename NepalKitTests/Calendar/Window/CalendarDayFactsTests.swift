// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import Testing
@testable import NepalKit

struct CalendarDayFactsTests {
    @Test func wordsTheTithiWithItsLunarMonthInEitherStyle() throws {
        let janai = BikramSambatDate(year: 2083, month: 5, day: 12)
        let latin = try #require(CalendarDayFacts(janai, settings: DisplaySettings(digits: .latin, monthNames: .transliterated)))
        #expect(latin.tithi == "Shrawan Purnima")
        let nepali = try #require(CalendarDayFacts(
            BikramSambatDate(year: 2083, month: 5, day: 13), settings: DisplaySettings(digits: .devanagari, monthNames: .nepali)
        ))
        #expect(nepali.tithi == "भदौ कृष्ण प्रतिपदा")
    }

    @Test func sunTimesAreTwentyFourHourNepalTime() throws {
        let facts = try #require(CalendarDayFacts(
            BikramSambatDate(year: 2083, month: 8, day: 29), settings: DisplaySettings(digits: .devanagari, monthNames: .nepali)
        ))
        #expect(facts.sunrise.hasPrefix("०६:"))
        #expect(facts.sunset.hasPrefix("१७:"))
    }

    @Test func aDayOutsideTheDatasetHasNoFacts() {
        #expect(CalendarDayFacts(BikramSambatDate(year: 2090, month: 1, day: 1), settings: DisplaySettings(digits: .latin, monthNames: .nepali)) == nil)
    }
}
