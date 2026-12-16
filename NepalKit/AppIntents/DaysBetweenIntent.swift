// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppIntents
import NepalKitCore
import NepalKitTools

/// How many days lie between two dates.
struct DaysBetweenIntent: AppIntent {
    static let title: LocalizedStringResource = "Count days between dates"

    static var description: IntentDescription {
        IntentDescription("Counts the days from one date to another, and says both in Bikram Sambat.")
    }

    static let supportedModes: IntentModes = .background

    @Parameter(title: "From", description: "Leave empty for today.")
    var start: Date?

    @Parameter(title: "To", requestValueDialog: IntentDialog("Count the days to which date?"))
    var end: Date

    static var parameterSummary: some ParameterSummary { Summary("Days from \(\.$start) to \(\.$end)") }

    func perform() async throws -> some IntentResult & ReturnsValue<Int> & ProvidesDialog {
        let settings = SettingsStore()
        let answer = try Self.answer(from: start, to: end, now: .now, timeZone: settings.timeReference.timeZone)
        let dialog = Self.dialog(answer, monthNames: settings.settings.monthNames)
        return .result(value: answer.days, dialog: IntentDialog(stringLiteral: dialog))
    }

    struct Answer {
        let days: Int
        let start: DayFacts
        let end: DayFacts
    }

    static func answer(
        from start: Date?, to end: Date, now: Date, timeZone: TimeZone,
        calendar: Calendar = GregorianToBikramSambatIntent.userGregorian()
    ) throws -> Answer {
        let tools = try IntentCalendar.tools(now: now, timeZone: timeZone)
        let first = try IntentCalendar.day(start, tools: tools, calendar: calendar)
        let last = try IntentCalendar.day(end, tools: tools, calendar: calendar)
        return try IntentCalendar.run { () throws(ToolFailure) in
            try Answer(days: tools.days(from: first, to: last), start: tools.day(first), end: tools.day(last))
        }
    }

    static func dialog(_ answer: Answer, monthNames: MonthNameStyle) -> String {
        let start = IntentCalendar.spoken(answer.start, monthNames: monthNames)
        let end = IntentCalendar.spoken(answer.end, monthNames: monthNames)
        return switch answer.days {
        case 0: "That's the same day, \(start)."
        case 1...: "\(IntentCalendar.days(answer.days)) from \(start) to \(end)."
        default: "\(end) is \(IntentCalendar.days(-answer.days)) before \(start)."
        }
    }
}
