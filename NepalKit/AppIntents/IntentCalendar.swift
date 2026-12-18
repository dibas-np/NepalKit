// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitTools

nonisolated enum IntentCalendar {
    static func tools(now: Date, timeZone: TimeZone) throws -> CalendarTools {
        guard let today = GregorianDate.today(now: now, timeZone: timeZone) else {
            throw SiriIntentError(dialog: "NepalKit couldn't read today's date.")
        }
        return CalendarTools(today: today, dataset: AppData.dataset)
    }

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

    static func spoken(_ facts: DayFacts, monthNames: MonthNameStyle) -> String {
        let bs = BikramSambatDate(year: facts.bikramSambat.year, month: facts.bikramSambat.month, day: facts.bikramSambat.day)
        let ad = GregorianDate(year: facts.gregorian.year, month: facts.gregorian.month, day: facts.gregorian.day)
        return "\(IntentAnswers.weekdayPrefix(ad.weekday, monthNames: monthNames))\(IntentAnswers.spoken(bs, monthNames: monthNames)), "
            + IntentAnswers.spoken(ad)
    }

    static func days(_ count: Int) -> String {
        count == 1 ? "1 day" : "\(IntentAnswers.number(count)) days"
    }
}
