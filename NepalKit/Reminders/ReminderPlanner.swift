// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore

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
    var briefMinute: Int?
    /// The Mac's own clock, which sets when a reminder fires; the reference
    /// zone passed to `plan` sets which day it is about.
    var clockZone: TimeZone = .current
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
               let fire = moment(gregorian, daysBefore: 1, hour: Self.eveningHour) {
                requests.append(ReminderRequest(
                    id: "holiday-\(day.year)-\(day.month)-\(day.day)", title: Strings.holidayTomorrowTitle,
                    body: names.isEmpty ? day.formatted(settings) : names.joined(separator: ", "), fireDate: fire,
                    category: .month, isTimeSensitive: false, link: AppLink.calendar(day).url
                ))
            } else if remindsHolidays, day.day == 1, let fire = moment(gregorian, daysBefore: 1, hour: Self.eveningHour) {
                requests.append(ReminderRequest(
                    id: "month-\(day.year)-\(day.month)",
                    title: Strings.monthBeginsTitle(BikramSambatDate.monthName(day.month, style: settings.monthNames)),
                    body: "\(day.formatted(settings)) · \(gregorian.formatted(digits: settings.digits))", fireDate: fire,
                    category: .month, isTimeSensitive: false, link: AppLink.calendar(day).url
                ))
            }
            for festival in festivals.festivals(on: day) where remindsFestivals && followedFestivals.contains(festival.english) {
                guard let fire = moment(gregorian, daysBefore: Self.festivalLead, hour: Self.morningHour) else { continue }
                requests.append(ReminderRequest(
                    id: "festival-\(day.year)-\(day.month)-\(day.day)-\(festival.english)",
                    title: Strings.festivalSoonTitle(festival.name(style: settings.monthNames), days: Self.festivalLead),
                    body: "\(day.formatted(settings)) · \(gregorian.formatted(digits: settings.digits))", fireDate: fire,
                    category: .festivals, isTimeSensitive: false, link: AppLink.calendar(day).url
                ))
            }
        }
        if remindsBirthdays {
            requests += birthdayRequests(events: events.filter { $0.time == nil }, today: today, settings: settings)
            requests += timedRequests(events: events, today: todayAD, timeZone: timeZone, settings: settings)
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
        events: [PersonalEvent], today: BikramSambatDate, settings: DisplaySettings
    ) -> [ReminderRequest] {
        events.flatMap { event -> [ReminderRequest] in
            guard let lead = event.alertDaysBefore else { return [] }
            let isBirthday = event.repeats == .yearlyOnDate || event.repeats == .yearlyOnTithi
            return event.nextDates(from: today, count: 3, in: dataset).compactMap { date in
                guard let gregorian = GregorianDate(date, in: dataset),
                      let fire = moment(gregorian, daysBefore: lead, hour: Self.morningHour)
                else { return nil }
                return ReminderRequest(
                    id: "event-\(CalendarCopies.eventKey(of: event))-\(date.year)-\(date.month)-\(date.day)", title: event.title,
                    body: "\(Strings.countdown(lead, digits: settings.digits)) · \(date.formatted(settings))", fireDate: fire,
                    category: .birthdays, isTimeSensitive: isBirthday && lead == 0, link: AppLink.calendar(date).url
                )
            }
        }
    }

    private func timedRequests(
        events: [PersonalEvent], today: GregorianDate, timeZone: TimeZone, settings: DisplaySettings
    ) -> [ReminderRequest] {
        // The event's zone can still be on yesterday.
        guard let from = today.advanced(byDays: -1).flatMap({ BikramSambatDate($0, in: dataset) }) ?? BikramSambatDate(today, in: dataset) else { return [] }
        return events.flatMap { event -> [ReminderRequest] in
            guard let time = event.time, let lead = event.alertMinutesBefore else { return [] }
            return event.nextDates(from: from, count: 4, in: dataset).compactMap { date in
                guard let span = time.span(startingOn: date, in: dataset),
                      let day = GregorianDate.today(now: span.start, timeZone: timeZone).flatMap({ BikramSambatDate($0, in: dataset) })
                else { return nil }
                return ReminderRequest(
                    id: "event-\(CalendarCopies.eventKey(of: event))-\(date.year)-\(date.month)-\(date.day)", title: event.title,
                    body: "\(AppleCalendarModel.timeText(from: span.start, to: span.end, in: timeZone)) · \(day.formatted(settings))",
                    fireDate: span.start.addingTimeInterval(-Double(lead) * 60), category: .birthdays, isTimeSensitive: true,
                    link: AppLink.calendar(day).url
                )
            }
        }
    }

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

    private func briefRequests(
        days: [(BikramSambatDate, GregorianDate)], minute: Int, events: [PersonalEvent], timeZone: TimeZone, settings: DisplaySettings
    ) -> [ReminderRequest] {
        days.compactMap { day, gregorian in
            guard let fire = moment(gregorian, daysBefore: 0, hour: minute / 60, minute: minute % 60),
                  let brief = DailyBrief(
                    day, events: events, appleEvents: appleEvents[gregorian] ?? [], timeZone: timeZone, settings: settings,
                    dataset: dataset, festivals: festivals, holidays: holidays
                  )
            else { return nil }
            return ReminderRequest(
                id: "brief-\(day.year)-\(day.month)-\(day.day)", title: brief.title, body: brief.body,
                fireDate: fire, category: .brief, isTimeSensitive: false,
                link: AppLink.calendar(day).url
            )
        }
    }

    private func moment(_ day: GregorianDate, daysBefore: Int, hour: Int, minute: Int = 0) -> Date? {
        guard let target = day.advanced(byDays: -daysBefore), let midnight = CalendarTimeLayout.midnight(target, in: clockZone) else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = clockZone
        return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: midnight)
    }
}
