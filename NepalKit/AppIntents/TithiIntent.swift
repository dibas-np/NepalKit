// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppIntents
import NepalKitCore
import NepalKitTools

/// "What is today's tithi?": the lunar day at Kathmandu sunrise.
struct TithiIntent: AppIntent {
    static let title: LocalizedStringResource = "What tithi is it"

    static var description: IntentDescription {
        IntentDescription(
            "Says the tithi of a day at Kathmandu sunrise, computed from the Sun and Moon. Near sunrise it can differ by a day from a printed Panchanga."
        )
    }

    static let supportedModes: IntentModes = .background

    @Parameter(title: "Date", description: "Leave empty for today.")
    var date: Date?

    static var parameterSummary: some ParameterSummary { Summary("Tithi on \(\.$date)") }

    func perform() async throws -> some IntentResult & ReturnsValue<String> & ProvidesDialog {
        let settings = SettingsStore()
        let facts = try Self.facts(on: date, now: .now, timeZone: settings.timeReference.timeZone)
        let monthNames = settings.settings.monthNames
        return .result(value: Self.tithi(facts, monthNames: monthNames), dialog: IntentDialog(stringLiteral: Self.dialog(facts, isToday: date == nil, monthNames: monthNames)))
    }

    static func facts(
        on date: Date?, now: Date, timeZone: TimeZone, calendar: Calendar = GregorianToBikramSambatIntent.userGregorian()
    ) throws -> TithiFacts {
        let tools = try IntentCalendar.tools(now: now, timeZone: timeZone)
        let day = try IntentCalendar.day(date, tools: tools, calendar: calendar)
        return try IntentCalendar.run { () throws(ToolFailure) in try tools.tithi(on: day) }
    }

    static func tithi(_ facts: TithiFacts, monthNames: MonthNameStyle) -> String {
        monthNames == .nepali ? facts.tithiNepali : facts.tithi
    }

    static func dialog(_ facts: TithiFacts, isToday: Bool, monthNames: MonthNameStyle) -> String {
        let tithi = tithi(facts, monthNames: monthNames)
        let month = monthNames == .nepali ? facts.lunarMonthNepali : facts.lunarMonth
        let day = isToday ? "Today" : "On \(IntentCalendar.spoken(facts.day, monthNames: monthNames)),"
        return "\(day) the tithi at Kathmandu sunrise is \(tithi), in the lunar month of \(month)."
    }
}
