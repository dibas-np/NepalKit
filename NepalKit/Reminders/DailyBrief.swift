// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore

struct DailyBrief: Equatable {
    static let lineLimit = 4
    static let appleEventLimit = 3

    let title: String
    let lines: [String]

    var body: String { lines.joined(separator: "\n") }

    init?(
        _ day: BikramSambatDate, events: [PersonalEvent], appleEvents: [AppleCalendarEvent], timeZone: TimeZone,
        settings: DisplaySettings, dataset: CalendarDataset, festivals: FestivalCalendar, holidays: PublicHolidayCalendar
    ) {
        guard let gregorian = GregorianDate(day, in: dataset) else { return nil }
        let weekday = gregorian.weekday.flatMap { BikramSambatDate.weekdayName($0, style: settings.monthNames) }
        let tithi = DayPanchang(day, in: dataset)?.tithi.fullName(style: settings.monthNames)
        title = [weekday, day.formatted(settings, includesYear: false), tithi].compactMap(\.self).joined(separator: " · ")

        var lines: [String] = []
        let names = holidays.observances(on: day, festivals: festivals).map { $0.name(style: settings.monthNames) }.joined(separator: ", ")
        if holidays.isNationwideHoliday(day) {
            lines.append(Strings.briefHoliday(names))
        } else if !names.isEmpty {
            lines.append(names)
        }
        lines += events.filter { $0.time == nil && $0.nextDates(from: day, count: 1, in: dataset).first == day }.map(\.title)
        lines += events.compactMap { event in event.span(on: day, in: timeZone, dataset: dataset).map { (event.title, $0) } }
            .sorted { $0.1.start < $1.1.start }
            .map { "\(AppleCalendarModel.timeText(from: $1.start, to: $1.end, in: timeZone)) \($0)" }
        lines += appleEvents.prefix(Self.appleEventLimit).map { "\(AppleCalendarModel.timeText(for: $0, in: timeZone)) \($0.title)" }
        if appleEvents.count > Self.appleEventLimit {
            lines.append(Strings.briefMoreEvents(appleEvents.count - Self.appleEventLimit, digits: settings.digits))
        }
        if let next = UpcomingObservances.next(1, after: gregorian, horizon: 60, dataset: dataset, festivals: festivals, holidays: holidays).first,
           let name = next.festivals.first?.name(style: settings.monthNames) {
            lines.append(Strings.briefNext(name, days: next.daysAway, digits: settings.digits))
        }
        self.lines = Array(lines.prefix(Self.lineLimit))
    }
}
