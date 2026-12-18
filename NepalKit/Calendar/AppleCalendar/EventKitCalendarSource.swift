// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import EventKit
import NepalKitCore
import SwiftUI

/// Apple Calendar through EventKit. Events are read on this Mac and go nowhere else.
final class EventKitCalendarSource: AppleCalendarSource {
    let store = EKEventStore()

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

    func calendars() -> [AppleCalendarInfo] {
        store.calendars(for: .event).map {
            AppleCalendarInfo(id: $0.calendarIdentifier, title: $0.title, color: Color(nsColor: $0.color))
        }
    }

    func add(_ event: CalendarEvent) throws {
        guard let calendar = store.defaultCalendarForNewEvents,
              let day = Calendar.current.date(from: DateComponents(year: event.date.year, month: event.date.month, day: event.date.day))
        else { throw CocoaError(.fileWriteUnknown) }
        let item = EKEvent(eventStore: store)
        item.calendar = calendar
        item.title = event.title
        item.notes = event.notes
        item.isAllDay = true
        item.startDate = day
        item.endDate = day
        try store.save(item, span: .thisEvent)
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
                notes: event.notes
            )
        }
    }
}
