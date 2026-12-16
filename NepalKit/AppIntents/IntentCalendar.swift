// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitTools

/// The shared calendar tools as the date-math and tithi intents use them:
/// today in the person's time reference, dates from Shortcuts' date pickers,
/// and the tools' failures as Siri's answer.
nonisolated enum IntentCalendar {
    static func tools(now: Date, timeZone: TimeZone) throws -> CalendarTools {
        guard let today = GregorianDate.today(now: now, timeZone: timeZone) else {
            throw SiriIntentError(dialog: "NepalKit couldn't read today's date.")
        }
        return CalendarTools(today: today, dataset: AppData.dataset)
    }

    /// The day a date picker named, read on the Gregorian calendar; today when empty.
    static func day(_ date: Date?, tools: CalendarTools, calendar: Calendar) throws -> DayInput {
        guard let date else { return DayInput(tools.today) }
        guard let day = GregorianToBikramSambatIntent.namedDay(for: date, calendar: calendar) else {
            throw SiriIntentError(dialog: "NepalKit couldn't read that date.")
        }
        return DayInput(day)
    }

    static func run<T>(_ body: () throws(ToolFailure) -> T) throws -> T {
        do {
            return try body()
        } catch {
            throw SiriIntentError(dialog: "\(error.message)")
        }
    }

    /// "Friday, 1 Magh 2083, 15 January 2027".
    static func spoken(_ facts: DayFacts, monthNames: MonthNameStyle) -> String {
        let bs = BikramSambatDate(year: facts.bikramSambat.year, month: facts.bikramSambat.month, day: facts.bikramSambat.day)
        let ad = GregorianDate(year: facts.gregorian.year, month: facts.gregorian.month, day: facts.gregorian.day)
        return "\(IntentAnswers.weekdayPrefix(ad.weekday, monthNames: monthNames))\(IntentAnswers.spoken(bs, monthNames: monthNames)), "
            + IntentAnswers.spoken(ad)
    }

    /// "1 day", "45 days".
    static func days(_ count: Int) -> String {
        count == 1 ? "1 day" : "\(IntentAnswers.number(count)) days"
    }
}
