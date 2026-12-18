// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitTools
import Testing
@testable import NepalKit

/// The popover's converter reads a date typed in either calendar.
@MainActor
struct TypedConverterTests {
    private let today = GregorianDate(year: 2026, month: 12, day: 18)
    private var tools: CalendarTools { CalendarTools(today: today, dataset: AppData.dataset) }

    @Test func aBikramSambatDateConvertsToGregorian() throws {
        let model = ConverterModel(direction: .adToBS)
        #expect(model.take("Magh 1 2083", tools: tools))
        let pair = try #require(model.pair)
        #expect(model.direction == .bsToAD)
        #expect(pair.bikramSambat == BikramSambatDate(year: 2083, month: 10, day: 1))
        #expect(pair.gregorian == GregorianDate(year: 2027, month: 1, day: 15))
        #expect(model.isoWeek == 2)
    }

    @Test func aGregorianDateConvertsToBikramSambat() throws {
        let model = ConverterModel(direction: .bsToAD)
        #expect(model.take("15 Jan 2027", tools: tools))
        #expect(model.direction == .adToBS)
        #expect(try #require(model.pair).bikramSambat == BikramSambatDate(year: 2083, month: 10, day: 1))
    }

    @Test func relativeDaysCountFromToday() throws {
        let model = ConverterModel(direction: .adToBS)
        #expect(model.take("tomorrow", tools: tools))
        #expect(try #require(model.pair).gregorian == GregorianDate(year: 2026, month: 12, day: 19))
        #expect(model.facts(tools: tools)?.daysFromToday == 1)
    }

    @Test func textThatIsNoDateLeavesTheAnswer() throws {
        let model = ConverterModel(direction: .bsToAD)
        #expect(model.take("Magh 1 2083", tools: tools))
        #expect(!model.take("next purnima", tools: tools))
        #expect(!model.take("Chaitra 40 2083", tools: tools))
        #expect(try #require(model.pair).bikramSambat == BikramSambatDate(year: 2083, month: 10, day: 1))
    }

    @Test func aSwappedDateReadsBack() throws {
        let model = ConverterModel(direction: .bsToAD)
        #expect(model.take("Magh 1 2083", tools: tools))
        model.toggleDirection()
        let typed = try #require(model.typedInput)
        #expect(typed == "15 January 2027")
        #expect(model.take(typed, tools: tools))
        #expect(model.direction == .adToBS)
        #expect(try #require(model.pair).bikramSambat == BikramSambatDate(year: 2083, month: 10, day: 1))
    }

    @Test func festivalsOnTheDayAreKnown() throws {
        let model = ConverterModel(direction: .bsToAD)
        #expect(model.take("Magh 1 2083", tools: tools))
        let names = try #require(model.facts(tools: tools)).observances.map(\.english)
        #expect(names.contains { $0.localizedStandardContains("Maghe Sankranti") })
    }

    @Test func aGregorianInputTypesBackAsGregorian() throws {
        let model = ConverterModel(direction: .bsToAD)
        #expect(model.take("15 January 2027", tools: tools))
        #expect(model.typedInput == "15 January 2027")
        model.toggleDirection()
        #expect(model.typedInput == "1 Magh 2083")
        #expect(model.take("in 2 days", tools: tools))
        #expect(try #require(model.pair).gregorian == GregorianDate(year: 2026, month: 12, day: 20))
    }

    @Test func outsideTheCalendarThereIsNothingToShow() {
        let model = ConverterModel(direction: .bsToAD)
        #expect(!model.take("1 Baisakh 2200", tools: tools))
        #expect(!model.take("", tools: tools))
    }
}
