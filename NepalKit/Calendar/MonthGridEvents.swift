// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import NepalKitStore
import SwiftUI

struct MonthGridEvent: Hashable, Identifiable {
    let item: CalendarItem
    let title: String
    let time: String?
    let color: Color
    /// When it starts, or nil for an all-day event.
    let start: Date?

    var id: CalendarItem { item }

    init(_ event: AppleCalendarEvent, in timeZone: TimeZone) {
        item = .apple(event)
        title = event.title
        time = event.isAllDay ? nil : AppleCalendarModel.timeText(for: event, in: timeZone)
        color = event.color
        start = event.isAllDay ? nil : event.start
    }

    init(_ event: PersonalEvent, on day: BikramSambatDate, in timeZone: TimeZone) {
        let span = event.span(on: day, in: timeZone)
        item = .personal(event)
        title = event.title
        time = span.map { AppleCalendarModel.timeText(from: $0.start, to: $0.end, in: timeZone) }
        color = ObservanceKind.personalEvent.color
        start = span?.start
    }

    static func inOrder(_ events: [MonthGridEvent]) -> [MonthGridEvent] {
        events.sorted { ($0.start ?? .distantPast) < ($1.start ?? .distantPast) }
    }

    static func events(
        on day: BikramSambatDate, _ gregorian: GregorianDate, in timeZone: TimeZone,
        apple: AppleCalendarModel?, personal: PersonalEventsModel?
    ) -> [MonthGridEvent] {
        let theirs = apple?.events(from: gregorian, days: 1, timeZone: timeZone)[gregorian] ?? []
        let own = personal?.byDay(from: day, through: day, in: timeZone)[day] ?? []
        return inOrder(theirs.map { MonthGridEvent($0, in: timeZone) } + own.map { MonthGridEvent($0, on: day, in: timeZone) })
    }
}

extension MonthGridModel {
    func events(apple: AppleCalendarModel?, personal: PersonalEventsModel?) -> [GregorianDate: [MonthGridEvent]] {
        let days = weeks.joined().compactMap(\.self)
        guard let first = days.first, let last = days.last else { return [:] }
        var byDay = (apple?.events(from: first.gregorian, days: days.count, timeZone: timeZone) ?? [:])
            .mapValues { $0.map { MonthGridEvent($0, in: timeZone) } }
        let own = personal?.byDay(from: first.bikramSambat, through: last.bikramSambat, in: timeZone) ?? [:]
        for day in days {
            guard let events = own[day.bikramSambat] else { continue }
            byDay[day.gregorian, default: []] += events.map { MonthGridEvent($0, on: day.bikramSambat, in: timeZone) }
        }
        return byDay.mapValues(MonthGridEvent.inOrder)
    }
}
