// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import EventKit
import NepalKitCore
import SwiftUI

final class EventKitCalendarSource: AppleCalendarSource {
    let store = EKEventStore()
    // Events are kept on the Mac's own clock; a Buddhist or Japanese system
    // calendar would put the copies in the wrong year.
    private var gregorian: Calendar { Calendar(identifier: .gregorian) }

    var access: CalendarAccess {
        switch EKEventStore.authorizationStatus(for: .event) {
        case .fullAccess: .fullAccess
        case .writeOnly: .writeOnly
        case .notDetermined: .notDetermined
        default: .denied
        }
    }

    var changeNotification: Notification.Name { .EKEventStoreChanged }

    func requestFullAccess() async -> Bool {
        (try? await store.requestFullAccessToEvents()) ?? false
    }

    /// Every calendar but NepalKit's own, whose copies NepalKit already shows.
    func calendars() -> [AppleCalendarInfo] {
        let own = try? nepalKitCalendar(creating: false)
        return store.calendars(for: .event).filter { $0.calendarIdentifier != own?.calendarIdentifier }.map {
            AppleCalendarInfo(id: $0.calendarIdentifier, title: $0.title, color: Color(nsColor: $0.color))
        }
    }

    func events(from start: Date, to end: Date, calendarIDs: Set<String>) -> [AppleCalendarEvent] {
        let calendars = store.calendars(for: .event).filter { calendarIDs.contains($0.calendarIdentifier) }
        guard !calendars.isEmpty else { return [] }
        let predicate = store.predicateForEvents(withStart: start, end: end, calendars: calendars)
        return store.events(matching: predicate).map { event in
            AppleCalendarEvent(
                id: (event.eventIdentifier ?? event.calendarItemIdentifier) + "\(event.startDate.timeIntervalSince1970)",
                title: event.title ?? "",
                calendarID: event.calendar.calendarIdentifier,
                color: Color(nsColor: event.calendar.color),
                start: event.startDate,
                end: event.endDate,
                isAllDay: event.isAllDay,
                location: event.location,
                notes: event.notes,
                eventIdentifier: event.eventIdentifier
            )
        }
    }

    func details(of event: AppleCalendarEvent) -> AppleEventDetails? {
        guard let identifier = event.eventIdentifier, let item = store.event(withIdentifier: identifier) else { return nil }
        return AppleEventDetails(
            url: item.url,
            recurrence: item.recurrenceRules?.first.flatMap(Self.recurrence),
            alertsBefore: (item.alarms ?? []).filter { $0.absoluteDate == nil }.map { -$0.relativeOffset },
            attendees: (item.attendees ?? []).map(Self.attendee)
        )
    }

    func canChange(_ event: AppleCalendarEvent) -> Bool {
        changeableItem(event) != nil
    }

    func change(_ event: AppleCalendarEvent, to edit: AppleEventEdit) throws {
        guard let item = changeableItem(event),
              let start = gregorian.date(byAdding: .day, value: edit.daysMoved, to: item.startDate),
              let end = gregorian.date(byAdding: .day, value: edit.daysMoved, to: item.endDate)
        else { throw CocoaError(.fileWriteUnknown) }
        item.title = edit.title
        item.notes = edit.notes
        // Setting the same text again would drop the place's map.
        if item.location ?? "" != edit.location { item.location = edit.location }
        item.startDate = start
        item.endDate = end
        try store.save(item, span: .thisEvent)
    }

    func remove(_ event: AppleCalendarEvent) throws {
        guard let item = changeableItem(event) else { throw CocoaError(.fileWriteUnknown) }
        try store.remove(item, span: .thisEvent)
    }

    /// The identifier of a repeating event finds its first date, not the one shown, and
    /// changing an event with guests writes to them, so both are left to Calendar.
    private func changeableItem(_ event: AppleCalendarEvent) -> EKEvent? {
        guard let identifier = event.eventIdentifier, let item = store.event(withIdentifier: identifier),
              item.calendar.allowsContentModifications, !item.hasRecurrenceRules, !item.isDetached, !item.hasAttendees
        else { return nil }
        return item
    }

    private static let calendarIDKey = "nepalKitCalendarID"

    func copies(from start: Date, to end: Date) -> [SavedCopy] {
        guard let calendar = try? nepalKitCalendar(creating: false) else { return [] }
        let predicate = store.predicateForEvents(withStart: start, end: end, calendars: [calendar])
        return store.events(matching: predicate).compactMap { event in
            guard let key = CalendarCopies.key(from: event.url), let id = event.eventIdentifier else { return nil }
            let day = gregorian.dateComponents([.year, .month, .day], from: event.startDate)
            guard let year = day.year, let month = day.month, let date = day.day else { return nil }
            return SavedCopy(id: id, copy: CalendarCopy(
                key: key, title: event.title ?? "", date: GregorianDate(year: year, month: month, day: date), notes: event.notes ?? "",
                location: event.location ?? "",
                span: event.isAllDay ? nil : DateInterval(start: event.startDate, end: event.endDate)
            ))
        }
    }

    func save(_ copy: CalendarCopy) throws {
        guard let calendar = try nepalKitCalendar(creating: true),
              let day = gregorian.date(from: DateComponents(year: copy.date.year, month: copy.date.month, day: copy.date.day))
        else { throw CocoaError(.fileWriteUnknown) }
        let event = EKEvent(eventStore: store)
        event.calendar = calendar
        event.title = copy.title
        event.notes = copy.notes
        event.location = copy.location.isEmpty ? nil : copy.location
        event.url = CalendarCopies.url(for: copy.key)
        event.isAllDay = copy.span == nil
        event.startDate = copy.span?.start ?? day
        event.endDate = copy.span?.end ?? day
        try store.save(event, span: .thisEvent)
    }

    func removeCopy(_ id: String) throws {
        guard let event = store.event(withIdentifier: id), CalendarCopies.key(from: event.url) != nil else { return }
        try store.remove(event, span: .thisEvent)
    }

    private func nepalKitCalendar(creating: Bool) throws -> EKCalendar? {
        let defaults = UserDefaults.standard
        if let id = defaults.string(forKey: Self.calendarIDKey), let calendar = store.calendar(withIdentifier: id) { return calendar }
        // Another Mac on the same iCloud account may have made it already.
        if let made = store.calendars(for: .event).first(where: {
            $0.title == Strings.nepalKitCalendarTitle && $0.allowsContentModifications && $0.source == iCloudSource
        }) {
            defaults.set(made.calendarIdentifier, forKey: Self.calendarIDKey)
            return made
        }
        guard creating else { return nil }
        let calendar = EKCalendar(for: .event, eventStore: store)
        calendar.title = Strings.nepalKitCalendarTitle
        calendar.color = .systemPurple
        calendar.source = iCloudSource
            ?? store.defaultCalendarForNewEvents?.source
            ?? store.sources.first { $0.sourceType == .local }
        try store.saveCalendar(calendar, commit: true)
        defaults.set(calendar.calendarIdentifier, forKey: Self.calendarIDKey)
        return calendar
    }

    private var iCloudSource: EKSource? {
        store.sources.first { $0.sourceType == .calDAV && $0.title == "iCloud" }
    }

    private static func recurrence(_ rule: EKRecurrenceRule) -> EventRecurrence? {
        let frequency: EventRecurrence.Frequency = switch rule.frequency {
        case .daily: .daily
        case .weekly: .weekly
        case .monthly: .monthly
        case .yearly: .yearly
        @unknown default: .daily
        }
        return EventRecurrence(frequency: frequency, interval: rule.interval)
    }

    private static func attendee(_ participant: EKParticipant) -> EventAttendee {
        let email = participant.url.absoluteString.replacing("mailto:", with: "")
        let response: EventAttendee.Response = switch participant.participantStatus {
        case .accepted: .accepted
        case .declined: .declined
        case .tentative: .tentative
        default: .pending
        }
        return EventAttendee(name: participant.name ?? email, response: response)
    }
}
