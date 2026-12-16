// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore

/// A date as a question names it: the year may be left out.
public struct AskDate: Equatable, Sendable {
    public let calendar: CalendarKind
    public let year: Int?
    public let month: Int
    public let day: Int

    public init(_ calendar: CalendarKind, year: Int?, month: Int, day: Int) {
        self.calendar = calendar
        self.year = year
        self.month = month
        self.day = day
    }
}

/// What a question to NepalKit asks, before any date is worked out.
public enum AskQuery: Equatable, Sendable {
    /// A day: "15 Poush 2083", "2027-01-15", "१५ पुस".
    case day(AskDate)
    /// Days from today: "tomorrow", "भोलि", "in 10 days", "३ दिन अघि".
    case relative(Int)
    /// How many days from today to a date: "days until 1 Magh".
    case daysUntil(AskDate)
    /// The tithi on a day: "tithi tomorrow", "आजको तिथि".
    case tithi(AskDate?, offset: Int)
    /// When a tithi next falls, in any paksha when none is named: "next purnima",
    /// "माघ शुक्ल पञ्चमी".
    case nextTithi(day: Int, paksha: Paksha?, lunarMonth: Int?)
    /// A festival or holiday by name: "when is Dashain", "तिहार कहिले".
    case festival(String)
    /// The festivals and holidays ahead.
    case upcoming
}
