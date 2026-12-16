// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import NepalKitStore

/// A coming festival or public holiday on the Watch's Festivals page.
public struct WatchFestivalRow: Hashable, Sendable, Identifiable {
    public let id: String
    public let name: String
    public let daysAway: Int
    /// "10 d".
    public let daysText: String
    /// "९ पुस".
    public let dateText: String
    public let isPublicHoliday: Bool
    public let gregorian: GregorianDate
    /// "Fri, 15 January 2027".
    public let gregorianText: String
    /// "Udhauli, in 8 days, 9 Poush", for VoiceOver.
    public let spoken: String

    /// The next `count` days with a festival or public holiday after `today`.
    public static func upcoming(
        after today: GregorianDate, count: Int = 12, settings: DisplaySettings, dataset: CalendarDataset = .bundled
    ) -> [WatchFestivalRow] {
        let latin = DisplaySettings(digits: .latin, monthNames: .transliterated)
        return UpcomingObservances.next(count, after: today, dataset: dataset).map { day in
            let festival = day.festivals.first
            let name = festival?.name(style: settings.monthNames) ?? WatchDayCopy.publicHoliday
            return WatchFestivalRow(
                id: "\(day.date.year)-\(day.date.month)-\(day.date.day)",
                name: name,
                daysAway: day.daysAway,
                daysText: WatchDayCopy.daysShort(day.daysAway, digits: settings.digits),
                dateText: day.date.formatted(settings, includesYear: false),
                isPublicHoliday: day.isPublicHoliday,
                gregorian: day.gregorian,
                gregorianText: [
                    day.gregorian.weekday.flatMap { BikramSambatDate.shortWeekdayName($0, style: settings.monthNames) },
                    day.gregorian.formatted(digits: settings.digits),
                ].compactMap(\.self).joined(separator: ", "),
                spoken: WatchDayCopy.festivalSpoken(
                    festival?.name(style: .transliterated) ?? WatchDayCopy.publicHoliday, days: day.daysAway,
                    date: day.date.formatted(latin, includesYear: false)
                )
            )
        }
    }
}
