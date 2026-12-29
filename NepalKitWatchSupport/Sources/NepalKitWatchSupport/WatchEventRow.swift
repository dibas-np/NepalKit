// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import NepalKitStore

/// The next date of one of the person's events, and its detail, on the Watch.
public struct WatchEventRow: Hashable, Sendable, Identifiable {
    public let id: String
    public let title: String
    public let daysAway: Int
    /// "10 d", or "today".
    public let daysText: String
    /// "IN 10 DAYS", over the detail.
    public let caption: String
    /// "१४ पुस".
    public let dateText: String
    /// "19:00" in Nepal Time, or nil for an all-day event.
    public let timeText: String?
    public let gregorian: GregorianDate
    /// "Tue, 29 December 2026".
    public let gregorianText: String
    /// "Poush Shukla Trayodashi" for a tithi birthday.
    public let lunarText: String?
    /// "Every year on the same tithi".
    public let repeatText: String
    /// "Alert 2 days before, 9 AM", or nil without an alert.
    public let alertText: String?
    /// "Aama, in 10 days, 14 Poush", for VoiceOver.
    public let spoken: String

    /// Each event's next date from `today` on, soonest first, at most `count`.
    public static func upcoming(
        _ events: [WatchEvent], from today: GregorianDate, count: Int = 12, settings: DisplaySettings,
        dataset: CalendarDataset = .bundled
    ) -> [WatchEventRow] {
        guard let todayNoon = today.noonUTC else { return [] }
        let latin = DisplaySettings(digits: .latin, monthNames: .transliterated)
        let rows = events.compactMap { event -> WatchEventRow? in
            guard let next = event.occurrences(from: today, count: 1, in: dataset).first, let noon = next.gregorian.noonUTC else { return nil }
            let (date, gregorian) = (next.date, next.gregorian)
            let days = Int((noon.timeIntervalSince(todayNoon) / 86_400).rounded())
            return WatchEventRow(
                id: "\(event.key)-\(date.year)-\(date.month)-\(date.day)",
                title: event.title,
                daysAway: days,
                daysText: days == 0 ? WatchDayCopy.relative(0, digits: settings.digits) : WatchDayCopy.daysShort(days, digits: settings.digits),
                caption: WatchDayCopy.relative(days, digits: settings.digits).uppercased(),
                dateText: date.formatted(settings, includesYear: false),
                timeText: next.timeText(digits: settings.digits),
                gregorian: gregorian,
                gregorianText: [
                    gregorian.weekday.flatMap { BikramSambatDate.shortWeekdayName($0, style: settings.monthNames) },
                    gregorian.formatted(digits: settings.digits),
                ].compactMap(\.self).joined(separator: ", "),
                lunarText: lunarText(event, style: settings.monthNames),
                repeatText: WatchDayCopy.repeats(event.repeats, date: date.formatted(settings, includesYear: false)),
                alertText: event.time == nil
                    ? event.alertDaysBefore.map(WatchDayCopy.alert(daysBefore:)) : event.alertMinutesBefore.map(WatchDayCopy.alert(minutesBefore:)),
                spoken: [
                    event.title, WatchDayCopy.relative(days, digits: .latin), date.formatted(latin, includesYear: false),
                    next.timeText(digits: .latin),
                ].compactMap(\.self).joined(separator: ", ")
            )
        }
        return Array(rows.sorted { ($0.daysAway, $0.timeText ?? "", $0.title) < ($1.daysAway, $1.timeText ?? "", $1.title) }.prefix(count))
    }

    /// The days from `today` to `window` days ahead with one of `events`, for the complications.
    public static func days(
        of events: [WatchEvent], from today: GregorianDate, within window: Int = 7, dataset: CalendarDataset = .bundled
    ) -> Set<GregorianDate> {
        let rows = upcoming(events, from: today, count: events.count, settings: .watch, dataset: dataset)
        return Set(rows.filter { $0.daysAway <= window }.map(\.gregorian))
    }

    private static func lunarText(_ event: WatchEvent, style: MonthNameStyle) -> String? {
        guard event.repeats.followsTheMoon, let lunarDay = event.lunarDay ?? LunarDay(event.date) else { return nil }
        let tithi = lunarDay.tithi.fullName(style: style)
        return event.repeats == .yearlyOnTithi ? "\(LunarMonth(month: lunarDay.month).name(style: style)) \(tithi)" : tithi
    }
}
