// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore

extension Strings {
    static let askLabel = "Ask NepalKit"
    static let askPrompt = "Ask: next Purnima, in 10 days, दशैं कहिले"
    static let askNoAnswer = "NepalKit couldn't read that. Try a date, “in 10 days”, a tithi or a festival's name."
    static let askAnswerSection = "Answer"

    /// A festival asked about that has passed this year, with no later date known.
    static func askFestivalPassed(_ name: String, on date: String, through year: String) -> String {
        "\(name) has passed for this year; the last day was \(date). NepalKit's festival dates run through \(year) BS, so the next isn't known yet."
    }
    static let showInCalendarLabel = "Show in Calendar"

    /// "Today", "Tomorrow", "In 30 days", "3 days ago".
    static func askWhen(_ days: Int, digits: DigitScript) -> String {
        switch days {
        case 0: todayLabel
        case 1: tomorrowLabel
        case -1: yesterdayLabel
        case 2...: "In \(digits.format(days)) days"
        default: "\(digits.format(-days)) days ago"
        }
    }

    /// "30 days", "1 day", "2 days ago".
    static func askDayCount(_ days: Int, digits: DigitScript) -> String {
        switch days {
        case 1: "1 day".replacing("1", with: digits.format(1))
        case 0...: "\(digits.format(days)) days"
        default: "\(askDayCount(-days, digits: digits)) ago"
        }
    }

    static func askUntil(_ date: String) -> String { "Until \(date)" }
}
