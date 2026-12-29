// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import SwiftUI
import Testing
@testable import NepalKit

@MainActor
struct GreetingCardTests {
    private let latin = DisplaySettings(digits: .latin, monthNames: .transliterated)

    private func card(_ english: String, _ nepali: String = "क", year: Int = 2083, from: String = "Arun") -> GreetingCard {
        let date = BikramSambatDate(year: year, month: 10, day: 1)
        return GreetingCard(
            item: FestivalItem(
                date: date, gregorian: GregorianDate(year: 2027, month: 1, day: 15),
                festival: Festival(nepali: nepali, english: english), isPublicHoliday: true
            ),
            from: from, style: .illustrated
        )
    }

    @Test func eachOccasionHasItsOwnGreeting() {
        #expect(card("Maghe Sankranti", "माघसङ्क्रान्ति").nepaliGreeting == "माघसङ्क्रान्तिको हार्दिक शुभकामना")
        #expect(card("Maghe Sankranti").englishGreeting == "Happy Maghe Sankranti")
        #expect(card("Maha Navami").englishGreeting == "Happy Dashain")
        #expect(card("Bhai Tika").nepaliGreeting == "शुभ दीपावली")
        #expect(card("Sonam Lhosar").englishGreeting == "Happy Lhosar")
        #expect(card("Nepali New Year", year: 2084).nepaliGreeting == "नयाँ वर्ष २०८४ को शुभकामना")
        #expect(card("Shahid Diwas (Martyrs' Day)").englishGreeting == "Warm wishes on Shahid Diwas (Martyrs' Day)")
    }

    @Test func theNamedFestivalsAreInTheCalendar() {
        let names = Set(FestivalsModel(now: AppData.previewInstant.addingTimeInterval(-200 * 86_400)).upcoming.map(\.festival))
        let found = Set(names.map(GreetingOccasion.init))
        #expect(found == Set(GreetingOccasion.allCases), "a renamed festival would lose its picture")
        #expect(names.filter { $0.english.hasSuffix("Lhosar") }.allSatisfy { GreetingOccasion($0) == .lhosar })
        #expect(names.filter { $0.english.hasSuffix("Tihar") }.allSatisfy { GreetingOccasion($0) == .tihar })
    }

    @Test func theFooterNamesTheSenderWhenThereIsOneAndBothDates() {
        #expect(card("Maghi", from: " Arun ").sender == "Arun" && card("Maghi", from: "  ").sender == nil)
        #expect(card("Maghi").dates(settings: latin) == "1 Magh 2083 · 15 January 2027")
    }

    @Test func labelsReadOnTheirBackgrounds() {
        for occasion in GreetingOccasion.allCases {
            let luminance = occasion.accent.resolve(in: EnvironmentValues()).luminance
            #expect(1.05 / (luminance + 0.05) >= 4.5, "\(occasion)")
        }
    }

    @Test func everySizeDrawsAtItsOwnShape() throws {
        for size in GreetingCard.Size.allCases {
            var card = card("Bhai Tika")
            card.size = size
            let renderer = ImageRenderer(content: GreetingCardView(card: card, settings: latin))
            #expect(renderer.nsImage?.size == size.points)
        }
    }

    @Test func pathsReadAbsoluteAndRelativeCommands() {
        #expect(Path(svg: "M10 20 h30 v40 H10Z").boundingRect == CGRect(x: 10, y: 20, width: 30, height: 40))
        #expect(Path(svg: "M0 0 L10 10 c0 10 10 10 10 0").currentPoint == CGPoint(x: 20, y: 10))
        #expect(Path(svg: "M-10 40 Q200 150 410 40").currentPoint == CGPoint(x: 410, y: 40))
    }
}
