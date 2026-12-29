// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore

/// A notification the Watch posts on its own: the evening before a new month
/// or a public holiday, at 6 PM where the wearer is, and an event's alert at
/// 9 AM where the wearer is, or before it starts when it has a time.
public struct WatchReminder: Hashable, Sendable {
    /// The same groups as the Mac's, so each can be muted on its own.
    public enum Category: String, Sendable, CaseIterable {
        case month
        case festivals
        case birthdays

        public var identifier: String { "nepalkit.\(rawValue)" }
    }

    public static let eveningHour = 18
    /// How many days ahead are planned, and at most how many: watchOS keeps 64 pending.
    public static let horizon = 45
    public static let limit = 40
    /// Every Watch reminder's identifier starts with this, so they can be replaced together.
    public static let idPrefix = "watch-"

    public let id: String
    public let title: String
    public let body: String
    public let category: Category
    public let fireDate: Date

    /// The reminders for the coming weeks after `now`, soonest first: new
    /// months and public holidays when `remindsMonthsAndHolidays`, and the
    /// alerts of `events`.
    public static func plan(
        now: Date, localTimeZone: TimeZone = .current, settings: DisplaySettings, remindsMonthsAndHolidays: Bool = true,
        events: [WatchEvent] = [], dataset: CalendarDataset = .bundled, festivals: FestivalCalendar = .panchanga,
        holidays: PublicHolidayCalendar = .gazette
    ) -> [WatchReminder] {
        guard let today = GregorianDate.today(now: now, timeZone: .nepal) else { return [] }
        let evenings = (remindsMonthsAndHolidays ? Array(1 ... horizon) : []).flatMap { offset -> [WatchReminder] in
            guard let gregorian = today.advanced(byDays: offset), let day = BikramSambatDate(gregorian, in: dataset),
                  let fire = evening(before: gregorian, in: localTimeZone)
            else { return [] }
            let when = "\(day.formatted(settings)) · \(gregorian.formatted(digits: settings.digits))"
            var found: [WatchReminder] = []
            if day.day == 1 {
                found.append(WatchReminder(
                    id: "\(idPrefix)month-\(day.year)-\(day.month)",
                    title: WatchDayCopy.monthStartsTomorrow(BikramSambatDate.monthName(day.month, style: settings.monthNames)),
                    body: when, category: .month, fireDate: fire
                ))
            }
            if holidays.isNationwideHoliday(day) {
                let names = holidays.observances(on: day, festivals: festivals).map { $0.name(style: settings.monthNames) }
                found.append(WatchReminder(
                    id: "\(idPrefix)holiday-\(day.year)-\(day.month)-\(day.day)", title: WatchDayCopy.holidayTomorrow,
                    body: names.isEmpty ? when : names.joined(separator: ", "), category: .month, fireDate: fire
                ))
            }
            return found
        }
        let alerts = eventAlerts(events, today: today, localTimeZone: localTimeZone, settings: settings, dataset: dataset)
        let end = now.addingTimeInterval(Double(horizon + 1) * 86_400)
        return Array((evenings + alerts).filter { $0.fireDate > now && $0.fireDate < end }.sorted { $0.fireDate < $1.fireDate }.prefix(limit))
    }

    /// Each alert of `events` from `today` on.
    private static func eventAlerts(
        _ events: [WatchEvent], today: GregorianDate, localTimeZone: TimeZone, settings: DisplaySettings, dataset: CalendarDataset
    ) -> [WatchReminder] {
        guard let start = BikramSambatDate(today, in: dataset) else { return [] }
        return events.flatMap { event -> [WatchReminder] in
            if event.time != nil {
                guard let lead = event.alertMinutesBefore else { return [] }
                return event.occurrences(from: today, count: 3, in: dataset).compactMap { next in
                    guard let start = next.start, let clock = next.timeText(digits: settings.digits) else { return nil }
                    return WatchReminder(
                        id: "\(idPrefix)event-\(event.key)-\(next.date.year)-\(next.date.month)-\(next.date.day)", title: event.title,
                        body: "\(clock) · \(next.date.formatted(settings))", category: .birthdays,
                        fireDate: start.addingTimeInterval(-Double(lead) * 60)
                    )
                }
            }
            guard let lead = event.alertDaysBefore else { return [] }
            return event.nextDates(from: start, count: 3, in: dataset).compactMap { date in
                guard let gregorian = GregorianDate(date, in: dataset),
                      let fire = gregorian.advanced(byDays: -lead).flatMap({ morning($0, in: localTimeZone) })
                else { return nil }
                return WatchReminder(
                    id: "\(idPrefix)event-\(event.key)-\(date.year)-\(date.month)-\(date.day)", title: event.title,
                    body: WatchDayCopy.eventDue(lead, date: date.formatted(settings), digits: settings.digits), category: .birthdays,
                    fireDate: fire
                )
            }
        }
    }

    /// Everything about `plan` that a pending reminder shows, so a plan that
    /// is already set can be left alone rather than replaced.
    public static func fingerprint(of plan: [WatchReminder]) -> String {
        plan.map { "\($0.id)|\($0.title)|\($0.body)|\($0.category.identifier)|\(Int($0.fireDate.timeIntervalSince1970))" }
            .joined(separator: "\n")
    }

    /// Reminders the wearer asked for, kept when the evening ones are replaced.
    public static let followedPrefix = "followed-"
    public static let morningHour = 9
    public static let festivalLead = 2

    /// A reminder two days before `row`'s day at 9 AM where the wearer is, or
    /// the day before when that has passed; nil when even that has.
    public static func festival(_ row: WatchFestivalRow, now: Date, localTimeZone: TimeZone = .current) -> WatchReminder? {
        let fire = [festivalLead, 1].lazy.compactMap { lead in
            row.gregorian.advanced(byDays: -lead).flatMap { morning($0, in: localTimeZone) }
        }.first { $0 > now }
        return fire.map {
            WatchReminder(
                id: "\(followedPrefix)\(row.id)", title: row.name, body: "\(row.dateText) · \(row.gregorianText)", category: .festivals,
                fireDate: $0
            )
        }
    }

    private static func morning(_ day: GregorianDate, in zone: TimeZone) -> Date? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar.date(from: DateComponents(year: day.year, month: day.month, day: day.day, hour: morningHour))
    }

    private static func evening(before day: GregorianDate, in zone: TimeZone) -> Date? {
        guard let eve = day.advanced(byDays: -1) else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar.date(from: DateComponents(year: eve.year, month: eve.month, day: eve.day, hour: eveningHour))
    }
}
