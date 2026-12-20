// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import Testing
@testable import NepalKit

@MainActor
struct GreetingCardTests {
    private let item = FestivalItem(
        date: BikramSambatDate(year: 2083, month: 10, day: 1),
        gregorian: GregorianDate(year: 2027, month: 1, day: 15),
        festival: Festival(nepali: "माघसङ्क्रान्ति", english: "Maghe Sankranti"),
        isPublicHoliday: true
    )

    @Test func theGreetingFollowsTheMonthNameSetting() {
        let card = GreetingCard(item: item, from: "Arun", style: .classic)
        #expect(card.greeting(style: .nepali) == "माघसङ्क्रान्तिको हार्दिक शुभकामना")
        #expect(card.greeting(style: .transliterated) == "Warm wishes on Maghe Sankranti")
    }

    @Test func theSignatureNamesTheSenderWhenThereIsOne() {
        let latin = DisplaySettings(digits: .latin, monthNames: .transliterated)
        #expect(GreetingCard(item: item, from: " Arun ", style: .plain).signature(settings: latin) == "From Arun · 1 Magh 2083")
        #expect(GreetingCard(item: item, from: "  ", style: .plain).signature(settings: latin) == "1 Magh 2083")
    }

    @Test func stylesAreSolidSystemColours() {
        #expect(GreetingCard.Style.allCases.map(\.title) == ["Classic", "Festive", "Evening", "Plain"])
        #expect(GreetingCard.Style.allCases.map { $0.background == nil } == [false, false, false, true])
        #expect(GreetingCard.Style.allCases.map(\.id) == GreetingCard.Style.allCases)
        #expect(item.followKey == "Maghe Sankranti")
    }
}
