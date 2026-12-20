// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import SwiftUI

struct GreetingCard: Hashable {
    enum Style: String, CaseIterable, Identifiable {
        case classic
        case festive
        case evening
        case plain

        var id: Self { self }

        var title: String {
            switch self {
            case .classic: Strings.greetingStyleClassic
            case .festive: Strings.greetingStyleFestive
            case .evening: Strings.greetingStyleEvening
            case .plain: Strings.greetingStylePlain
            }
        }

        var background: Color? {
            switch self {
            case .classic: .againstWhite(.red)
            case .festive: .againstWhite(.orange)
            case .evening: .againstWhite(.indigo)
            case .plain: nil
            }
        }
    }

    let item: FestivalItem
    var from: String
    var style: Style

    func greeting(style names: MonthNameStyle) -> String {
        names == .nepali ? "\(item.festival.nepali)को हार्दिक शुभकामना" : "Warm wishes on \(item.festival.english)"
    }

    func signature(settings: DisplaySettings) -> String {
        let name = from.trimmingCharacters(in: .whitespacesAndNewlines)
        return ([name.isEmpty ? nil : Strings.greetingFrom(name), item.date.formatted(settings)]).compactMap { $0 }.joined(separator: " · ")
    }
}
