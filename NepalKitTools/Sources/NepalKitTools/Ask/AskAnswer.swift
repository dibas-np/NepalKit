// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore

/// What NepalKit found for a question: facts only, for the app to word.
public enum AskAnswer: Equatable, Sendable {
    /// A day, from a date, an offset or a festival's name.
    case day(DayFacts)
    /// The days from today to a day.
    case daysUntil(DayFacts)
    /// The tithi on a day.
    case tithi(TithiFacts)
    /// The next day a tithi falls.
    case nextTithi(Tithi, lunarMonth: Int?, DayFacts)
    /// The festivals and holidays ahead.
    case upcoming([DayFacts])
}

extension CalendarTools {
    /// Works out `query` with NepalKit's own data; the failure says why not.
    public func answer(_ query: AskQuery) throws(ToolFailure) -> AskAnswer {
        switch query {
        case let .day(date): .day(try day(resolve(date)))
        case let .relative(days): .day(try adding(days, to: DayInput(today)))
        case let .daysUntil(date): .daysUntil(try day(resolve(date)))
        case let .tithi(date, offset): .tithi(try tithi(on: tithiDay(date, offset: offset)))
        case let .nextTithi(day, paksha, lunarMonth): try nextTithi(day: day, paksha: paksha, lunarMonth: lunarMonth)
        case let .festival(name): .day(try festival(named: name))
        case .upcoming: .upcoming(upcoming(5))
        }
    }

    private func tithiDay(_ date: AskDate?, offset: Int) throws(ToolFailure) -> DayInput {
        if let date { return resolve(date) }
        return try adding(offset, to: DayInput(today)).bikramSambat
    }

    /// A date without a year is the next one: this year's, or next year's once it has passed.
    public func resolve(_ date: AskDate) -> DayInput {
        if let year = date.year { return DayInput(date.calendar, year: year, month: date.month, day: date.day) }
        let thisYear = switch date.calendar {
        case .bikramSambat: BikramSambatDate(today, in: dataset)?.year ?? today.year
        case .gregorian: today.year
        }
        let candidate = DayInput(date.calendar, year: thisYear, month: date.month, day: date.day)
        guard let facts = try? day(candidate), let away = facts.daysFromToday, away < 0 else { return candidate }
        return DayInput(date.calendar, year: thisYear + 1, month: date.month, day: date.day)
    }

    private func nextTithi(day: Int, paksha: Paksha?, lunarMonth: Int?) throws(ToolFailure) -> AskAnswer {
        let candidates = (paksha.map { [$0] } ?? Paksha.allCases).compactMap { Tithi(paksha: $0, day: day) }
        var best: (Tithi, DayFacts)?
        for tithi in candidates {
            guard let next = try nextDates(of: tithi, lunarMonth: lunarMonth, count: 1).first else { continue }
            if (next.daysFromToday ?? .max) < (best?.1.daysFromToday ?? .max) { best = (tithi, next) }
        }
        guard let best else { throw ToolFailure("NepalKit's calendar has no such tithi ahead.") }
        return .nextTithi(best.0, lunarMonth: lunarMonth, best.1)
    }
}
