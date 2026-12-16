// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import NepalKitTools

/// An answer as rows to show: each a title, a line of detail and the day it
/// opens in the calendar.
enum AskAnswerRows {
    static func rows(_ answer: AskAnswer, settings: DisplaySettings) -> [CalendarSearchResult] {
        switch answer {
        case let .day(facts):
            [row(facts, title: date(facts).formatted(settings), settings: settings, names: true)]
        case let .daysUntil(facts):
            [CalendarSearchResult(
                title: Strings.askDayCount(facts.daysFromToday ?? 0, digits: settings.digits),
                detail: Strings.askUntil(date(facts).formatted(settings)), date: date(facts)
            )]
        case let .tithi(tithi):
            [row(tithi.day, title: settings.monthNames == .nepali ? tithi.tithiNepali : tithi.tithi, settings: settings, names: false)]
        case let .nextTithi(tithi, lunarMonth, facts):
            [row(facts, title: tithiTitle(tithi, lunarMonth: lunarMonth, style: settings.monthNames), settings: settings, names: false,
                 showsDate: true)]
        case let .upcoming(days):
            days.map { row($0, title: names($0, style: settings.monthNames), settings: settings, names: false, showsDate: true) }
        }
    }

    private static func row(
        _ facts: DayFacts, title: String, settings: DisplaySettings, names: Bool, showsDate: Bool = false
    ) -> CalendarSearchResult {
        let day = date(facts)
        let gregorian = GregorianDate(year: facts.gregorian.year, month: facts.gregorian.month, day: facts.gregorian.day)
        var parts = showsDate ? [day.formatted(settings)] : []
        parts.append(gregorian.formatted(digits: settings.digits))
        if let away = facts.daysFromToday { parts.append(Strings.askWhen(away, digits: settings.digits)) }
        if names, !facts.observances.isEmpty { parts.append(self.names(facts, style: settings.monthNames)) }
        return CalendarSearchResult(title: title, detail: parts.joined(separator: " · "), date: day)
    }

    private static func date(_ facts: DayFacts) -> BikramSambatDate {
        BikramSambatDate(year: facts.bikramSambat.year, month: facts.bikramSambat.month, day: facts.bikramSambat.day)
    }

    private static func names(_ facts: DayFacts, style: MonthNameStyle) -> String {
        facts.observances.map { style == .nepali ? $0.nepali : $0.english }.joined(separator: ", ")
    }

    private static func tithiTitle(_ tithi: Tithi, lunarMonth: Int?, style: MonthNameStyle) -> String {
        guard let lunarMonth else { return tithi.fullName(style: style) }
        return "\(LunarMonth(month: lunarMonth).name(style: style)) \(tithi.fullName(style: style))"
    }
}
