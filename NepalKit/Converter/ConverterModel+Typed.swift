// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitTools

/// The popover's converter: a date typed in either calendar, and what NepalKit
/// knows about that day.
extension ConverterModel {
    /// Reads `text` as one day in either calendar ("Magh 1 2083", "15 Jan 2027",
    /// "tomorrow", "१ माघ") and shows it. False when it names no single day
    /// NepalKit can convert, which leaves the last answer in place.
    @discardableResult
    func take(_ text: String, tools: CalendarTools) -> Bool {
        let input: DayInput
        switch AskParser.parse(text) {
        case .day(let date):
            input = tools.resolve(date)
        case .relative(let days):
            guard let facts = try? tools.adding(days, to: DayInput(tools.today)) else { return false }
            input = direction == .adToBS ? facts.gregorian : facts.bikramSambat
        default:
            return false
        }
        guard let day = try? input.resolve(in: tools.dataset) else { return false }
        show(day, writtenIn: input.calendar == .gregorian ? .adToBS : .bsToAD)
        return true
    }

    /// The facts for the shown day: weekday, how far from today, festivals.
    func facts(tools: CalendarTools) -> DayFacts? {
        guard let pair else { return nil }
        return try? tools.day(DayInput(pair.bikramSambat))
    }

    /// The input date in plain English, which `take` reads back: what the
    /// field shows after a swap.
    var typedInput: String? {
        guard let pair else { return nil }
        let english = DisplaySettings(digits: .latin, monthNames: .transliterated)
        return switch direction {
        case .bsToAD: pair.bikramSambat.formatted(english)
        case .adToBS: pair.gregorian.formatted(digits: .latin)
        }
    }

    /// The ISO week of the Gregorian day, as calendars number weeks.
    var isoWeek: Int? {
        guard let pair, let noon = pair.gregorian.noonUTC else { return nil }
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = .gmt
        return calendar.component(.weekOfYear, from: noon)
    }
}
