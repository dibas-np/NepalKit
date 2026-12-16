// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppIntents
import NepalKitCore
import NepalKitTools

/// When a tithi next falls: every lunar month, or once a year in a lunar
/// month, for a tithi birthday or a shraddha.
struct NextTithiIntent: AppIntent {
    static let title: LocalizedStringResource = "When is a tithi next"

    static var description: IntentDescription {
        IntentDescription(
            "Finds the next day a tithi falls at Kathmandu sunrise. Choose a lunar month for a yearly date, such as a tithi birthday or shraddha."
        )
    }

    static let supportedModes: IntentModes = .background

    @Parameter(title: "Paksha", requestValueDialog: IntentDialog("Shukla or Krishna paksha?"))
    var paksha: PakshaChoice

    @Parameter(title: "Day", description: "1 to 15; 15 is Purnima or Aunsi.", inclusiveRange: (1, 15),
               requestValueDialog: IntentDialog("Which day of the paksha, 1 to 15?"))
    var day: Int

    @Parameter(title: "Lunar month", description: "Leave empty for the next one in any month.")
    var lunarMonth: BikramSambatMonth?

    static var parameterSummary: some ParameterSummary {
        Summary("Next \(\.$paksha) \(\.$day) in \(\.$lunarMonth)")
    }

    func perform() async throws -> some IntentResult & ReturnsValue<Date> & ProvidesDialog {
        let settings = SettingsStore()
        let next = try Self.next(paksha.paksha, day: day, lunarMonth: lunarMonth?.rawValue, now: .now, timeZone: settings.timeReference.timeZone)
        let ad = GregorianDate(year: next.gregorian.year, month: next.gregorian.month, day: next.gregorian.day)
        guard let instant = BikramSambatToGregorianIntent.noonInUserCalendar(for: ad) else {
            throw SiriIntentError(dialog: "NepalKit couldn't build that date.")
        }
        let dialog = Self.dialog(paksha.paksha, day: day, lunarMonth: lunarMonth?.rawValue, next, monthNames: settings.settings.monthNames)
        return .result(value: instant, dialog: IntentDialog(stringLiteral: dialog))
    }

    static func next(_ paksha: Paksha, day: Int, lunarMonth: Int?, now: Date, timeZone: TimeZone) throws -> DayFacts {
        guard let tithi = Tithi(paksha: paksha, day: day) else {
            throw SiriIntentError(dialog: "A paksha has days 1 to 15.")
        }
        let tools = try IntentCalendar.tools(now: now, timeZone: timeZone)
        let dates = try IntentCalendar.run { () throws(ToolFailure) in try tools.nextDates(of: tithi, lunarMonth: lunarMonth, count: 1) }
        guard let next = dates.first else { throw SiriIntentError(dialog: "NepalKit's calendar has no such day ahead.") }
        return next
    }

    static func dialog(_ paksha: Paksha, day: Int, lunarMonth: Int?, _ next: DayFacts, monthNames: MonthNameStyle) -> String {
        let name = Tithi(paksha: paksha, day: day)?.fullName(style: monthNames) ?? ""
        let month = lunarMonth.map { " in \(LunarMonth(month: $0).name(style: monthNames))" } ?? ""
        let when = switch next.daysFromToday {
        case 0: "today,"
        case 1: "tomorrow,"
        default: "next on"
        }
        return "\(name)\(month) is \(when) \(IntentCalendar.spoken(next, monthNames: monthNames))."
    }
}
