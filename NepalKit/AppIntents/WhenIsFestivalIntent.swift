// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppIntents
import NepalKitCore
import NepalKitStore
import SwiftUI

/// "When is Maghe Sankranti?": the next date of a festival, in both calendars.
struct WhenIsFestivalIntent: AppIntent {
    static let title: LocalizedStringResource = "When is a festival"

    static var description: IntentDescription {
        IntentDescription("Says when a festival falls next, in Bikram Sambat and Gregorian.")
    }

    static let supportedModes: IntentModes = .background

    @Parameter(title: "Festival")
    var festival: FestivalEntity

    static var parameterSummary: some ParameterSummary { Summary("When is \(\.$festival)") }

    func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetView {
        let countdown = try Self.countdown(to: festival.id, now: .now)
        return .result(dialog: IntentDialog(stringLiteral: Self.dialog(festival.id, countdown))) {
            FestivalSnippet(name: festival.id, countdown: countdown, settings: SettingsStore().settings)
        }
    }

    static func countdown(
        to english: String, now: Date, timeZone: TimeZone = SettingsStore().timeReference.timeZone
    ) throws -> UpcomingObservance {
        guard let today = GregorianDate.today(now: now, timeZone: timeZone),
              let countdown = UpcomingObservances.countdown(to: english, from: today)
        else { throw SiriIntentError(dialog: "NepalKit doesn't have a date for \(english) yet.") }
        return countdown
    }

    static func dialog(_ english: String, _ countdown: UpcomingObservance, monthNames: MonthNameStyle = .transliterated) -> String {
        let when = switch countdown.daysAway {
        case 0: "today"
        case 1: "tomorrow"
        default: "in \(IntentAnswers.number(countdown.daysAway)) days"
        }
        let weekday = IntentAnswers.weekdayPrefix(countdown.gregorian.weekday, monthNames: monthNames)
        return "\(english) is \(when), on \(weekday)\(IntentAnswers.spoken(countdown.date, monthNames: monthNames)), "
            + "\(IntentAnswers.spoken(countdown.gregorian))."
    }
}
