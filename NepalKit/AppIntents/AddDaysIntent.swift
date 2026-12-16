// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppIntents
import NepalKitCore
import NepalKitTools

/// The date some days after, or before, another.
struct AddDaysIntent: AppIntent {
    static let title: LocalizedStringResource = "Add days to a date"

    static var description: IntentDescription {
        IntentDescription("Finds the date a number of days after a date, or before it when the number is negative, in Bikram Sambat and Gregorian.")
    }

    static let supportedModes: IntentModes = .background

    @Parameter(title: "Days", description: "Negative to count back.", requestValueDialog: IntentDialog("How many days?"))
    var days: Int

    @Parameter(title: "Date", description: "Leave empty for today.")
    var date: Date?

    static var parameterSummary: some ParameterSummary { Summary("\(\.$days) days after \(\.$date)") }

    func perform() async throws -> some IntentResult & ReturnsValue<BikramSambatDateEntity> & ProvidesDialog {
        let settings = SettingsStore()
        let answer = try Self.answer(days, after: date, now: .now, timeZone: settings.timeReference.timeZone)
        let bs = BikramSambatDate(year: answer.result.bikramSambat.year, month: answer.result.bikramSambat.month, day: answer.result.bikramSambat.day)
        guard let entity = BikramSambatDateEntity(bsDay: bs) else {
            throw SiriIntentError(dialog: "NepalKit couldn't build that date.")
        }
        let dialog = Self.dialog(days, answer, isToday: date == nil, monthNames: settings.settings.monthNames)
        return .result(value: entity, dialog: IntentDialog(stringLiteral: dialog))
    }

    struct Answer {
        let start: DayFacts
        let result: DayFacts
    }

    static func answer(
        _ days: Int, after date: Date?, now: Date, timeZone: TimeZone,
        calendar: Calendar = GregorianToBikramSambatIntent.userGregorian()
    ) throws -> Answer {
        let tools = try IntentCalendar.tools(now: now, timeZone: timeZone)
        let start = try IntentCalendar.day(date, tools: tools, calendar: calendar)
        return try IntentCalendar.run { () throws(ToolFailure) in
            try Answer(start: tools.day(start), result: tools.adding(days, to: start))
        }
    }

    static func dialog(_ days: Int, _ answer: Answer, isToday: Bool, monthNames: MonthNameStyle) -> String {
        let start = isToday ? "today" : IntentCalendar.spoken(answer.start, monthNames: monthNames)
        let result = IntentCalendar.spoken(answer.result, monthNames: monthNames)
        return switch days {
        case 0: "That's \(result)."
        case 1...: "\(IntentCalendar.days(days)) after \(start) is \(result)."
        default: "\(IntentCalendar.days(-days)) before \(start) is \(result)."
        }
    }
}
