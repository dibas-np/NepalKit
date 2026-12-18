// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitTools

extension ConverterModel {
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

    func facts(tools: CalendarTools) -> DayFacts? {
        guard let pair else { return nil }
        return try? tools.day(DayInput(pair.bikramSambat))
    }

    var typedInput: String? {
        guard let pair else { return nil }
        let english = DisplaySettings(digits: .latin, monthNames: .transliterated)
        return switch direction {
        case .bsToAD: pair.bikramSambat.formatted(english)
        case .adToBS: pair.gregorian.formatted(digits: .latin)
        }
    }

    var isoWeek: Int? {
        guard let pair, let noon = pair.gregorian.noonUTC else { return nil }
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = .gmt
        return calendar.component(.weekOfYear, from: noon)
    }
}
