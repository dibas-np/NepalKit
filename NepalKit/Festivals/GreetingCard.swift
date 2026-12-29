// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import SwiftUI

struct GreetingCard: Hashable {
    enum Style: CaseIterable, Identifiable {
        case illustrated
        case boldType

        var id: Self { self }

        var title: String {
            switch self {
            case .illustrated: Strings.greetingStyleIllustrated
            case .boldType: Strings.greetingStyleBoldType
            }
        }
    }

    enum Size: CaseIterable, Identifiable {
        case card
        case square
        case story

        var id: Self { self }

        var title: String {
            switch self {
            case .card: Strings.greetingSizeCard
            case .square: Strings.greetingSizeSquare
            case .story: Strings.greetingSizeStory
            }
        }

        var points: CGSize {
            switch self {
            case .card: CGSize(width: 400, height: 500)
            case .square: CGSize(width: 400, height: 400)
            case .story: CGSize(width: 360, height: 640)
            }
        }

        var artHeight: CGFloat {
            switch self {
            case .card: 290
            case .square: 232
            case .story: 397
            }
        }
    }

    let item: FestivalItem
    var from: String
    var style: Style
    var size: Size = .card

    var occasion: GreetingOccasion { GreetingOccasion(item.festival) }

    var nepaliGreeting: String {
        switch occasion {
        case .dashain: "विजयादशमीको हार्दिक शुभकामना"
        case .tihar: "शुभ दीपावली"
        case .lhosar: "ल्होसारको हार्दिक शुभकामना"
        case .newYear: "नयाँ वर्ष \(DigitScript.devanagari.format(item.date.year)) को शुभकामना"
        case .sankranti, .other: "\(item.festival.nepali)को हार्दिक शुभकामना"
        }
    }

    var englishGreeting: String {
        switch occasion {
        case .sankranti: "Happy \(item.festival.english)"
        case .dashain: "Happy Dashain"
        case .tihar: "Happy Tihar"
        case .lhosar: "Happy Lhosar"
        case .newYear: "Happy New Year \(item.date.year)"
        case .other: "Warm wishes on \(item.festival.english)"
        }
    }

    var sender: String? {
        let name = from.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? nil : name
    }

    func dates(settings: DisplaySettings) -> String {
        "\(item.date.formatted(settings)) · \(item.gregorian.formatted(digits: settings.digits))"
    }
}
