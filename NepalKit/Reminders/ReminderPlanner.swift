// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore

/// Works out the reminders for the coming weeks.
struct ReminderPlanner {
    /// How far ahead reminders are set, and at most how many: macOS keeps 64 pending.
    static let horizon = 60
    static let limit = 60
    static let morningHour = 9
    static let eveningHour = 18
    static let festivalLead = 2
    static let callWindowDays = 7
    static let briefDays = 7

    var remindsHolidays = true
    var remindsFestivals = true
    var remindsBirthdays = true
    var remindsCallWindow = false
    var familyZones: [TimeZone] = []
    var followedFestivals: Set<String> = []
    /// Minutes after midnight for the morning brief, or nil while it's off.
    var briefMinute: Int?
    /// The clock the brief's time is read on: the Mac's own, as the time picker
    /// shows it, even when the day it describes is Nepal's.
    var briefTimeZone: TimeZone = .current
    /// The person's Apple Calendar events on the brief's days.
    var appleEvents: [GregorianDate: [AppleCalendarEvent]] = [:]
    var dataset: CalendarDataset = AppData.dataset
    var festivals: FestivalCalendar = .panchanga
    var holidays: PublicHolidayCalendar = .gazette

    func plan(events: [PersonalEvent], now: Date, timeZone: TimeZone, settings: DisplaySettings) -> [ReminderRequest] {
        guard let todayAD = GregorianDate.today(now: now, timeZone: timeZone),
              let today = BikramSambatDate(todayAD, in: dataset)
        else { return [] }
        let days = (0 ... Self.horizon).compactMap { offset in
            todayAD.advanced(byDays: offset).flatMap { gregorian in BikramSambatDate(gregorian, in: dataset).map { ($0, gregorian) } }
        }
        var requests: [ReminderRequest] = []
        for (day, gregorian) in days {
            let names = holidays.observances(on: day, festivals: festivals).map { $0.name(style: settings.monthNames) }
            if remindsHolidays, holidays.isNationwideHoliday(day),
               let fire = moment(gregorian, daysBefore: 1, hour: Self.eveningHour, timeZone: timeZone) {
                requests.append(ReminderRequest(
                    id: "holiday-\(day.year)-\(day.month)-\(day.day)", title: Strings.holidayTomorrowTitle,
                    body: names.isEmpty ? day.formatted(settings) : names.joined(separator: ", "), fireDate: fire,
                    category: .month, isTimeSensitive: false, link: AppLink.calendar(day).url
                ))
            }
            for festival in festivals.festivals(on: day) where remindsFestivals && followedFestivals.contains(festival.english) {
                guard let fire = moment(gregorian, daysBefore: Self.festivalLead, hour: Self.morningHour, timeZone: timeZone) else { continue }
                requests.append(ReminderRequest(
                    id: "festival-\(day.year)-\(day.month)-\(day.day)-\(festival.english)",
                    title: Strings.festivalSoonTitle(festival.name(style: settings.monthNames), days: Self.festivalLead),
                    body: "\(day.formatted(settings)) · \(gregorian.formatted(digits: settings.digits))", fireDate: fire,
                    category: .festivals, isTimeSensitive: false, link: AppLink.calendar(day).url
                ))
            }
        }
        if remindsBirthdays {
            requests += birthdayRequests(events: events, today: today, timeZone: timeZone, settings: settings)
        }
        if remindsCallWindow, !familyZones.isEmpty {
            requests += callWindowRequests(days: days.prefix(Self.callWindowDays).map(\.1), timeZone: timeZone)
        }
        if let briefMinute {
            requests += briefRequests(days: Array(days.prefix(Self.briefDays)), minute: briefMinute, events: events,
                                      timeZone: timeZone, settings: settings)
        }
        let end = now.addingTimeInterval(Double(Self.horizon + 1) * 86_400)
        return Array(requests.filter { $0.fireDate > now && $0.fireDate < end }.sorted { $0.fireDate < $1.fireDate }.prefix(Self.limit))
    }

    private func birthdayRequests(
        events: [PersonalEvent], today: BikramSambatDate, timeZone: TimeZone, settings: DisplaySettings
    ) -> [ReminderRequest] {
        events.flatMap { event -> [ReminderRequest] in
            guard let lead = event.alertDaysBefore else { return [] }
            return event.nextDates(from: today, count: 3, in: dataset).compactMap { date in
                guard let gregorian = GregorianDate(date, in: dataset),
                      let fire = moment(gregorian, daysBefore: lead, hour: Self.morningHour, timeZone: timeZone)
                else { return nil }
                return ReminderRequest(
                    id: "event-\(Int(event.createdAt.timeIntervalSince1970))-\(date.year)-\(date.month)-\(date.day)", title: event.title,
                    body: "\(Strings.countdown(lead, digits: settings.digits)) · \(date.formatted(settings))", fireDate: fire,
                    category: .birthdays, isTimeSensitive: lead == 0, link: AppLink.calendar(date).url
                )
            }
        }
    }

    /// The start of each day's best time to call everyone.
    private func callWindowRequests(days: [GregorianDate], timeZone: TimeZone) -> [ReminderRequest] {
        days.compactMap { day in
            guard let window = CallWindow.best(on: day, in: timeZone, zones: [timeZone] + familyZones),
                  let date = BikramSambatDate(day, in: dataset)
            else { return nil }
            let until = window.end.formatted(Date.FormatStyle(date: .omitted, time: .shortened, timeZone: timeZone))
            return ReminderRequest(
                id: "call-\(day.year)-\(day.month)-\(day.day)", title: Strings.callWindowTitle, body: Strings.callWindowBody(until: until),
                fireDate: window.start, category: .family, isTimeSensitive: false, link: AppLink.calendar(date).url
            )
        }
    }

    /// Each morning's brief, at `minute` past midnight.
    private func briefRequests(
        days: [(BikramSambatDate, GregorianDate)], minute: Int, events: [PersonalEvent], timeZone: TimeZone, settings: DisplaySettings
    ) -> [ReminderRequest] {
        days.compactMap { day, gregorian in
            guard let midnight = CalendarTimeLayout.midnight(gregorian, in: briefTimeZone),
                  let brief = DailyBrief(
                    day, events: events, appleEvents: appleEvents[gregorian] ?? [], timeZone: timeZone, settings: settings,
                    dataset: dataset, festivals: festivals, holidays: holidays
                  )
            else { return nil }
            return ReminderRequest(
                id: "brief-\(day.year)-\(day.month)-\(day.day)", title: brief.title, body: brief.body,
                fireDate: midnight.addingTimeInterval(Double(minute) * 60), category: .brief, isTimeSensitive: false,
                link: AppLink.calendar(day).url
            )
        }
    }

    /// `hour` o'clock, `daysBefore` days before `day`, in `timeZone`.
    private func moment(_ day: GregorianDate, daysBefore: Int, hour: Int, timeZone: TimeZone) -> Date? {
        guard let target = day.advanced(byDays: -daysBefore), let midnight = CalendarTimeLayout.midnight(target, in: timeZone) else { return nil }
        return midnight.addingTimeInterval(Double(hour) * 3600)
    }
}
