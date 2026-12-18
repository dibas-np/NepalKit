// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import SwiftUI

/// What NepalKit may do with the person's Apple Calendar.
enum CalendarAccess: Equatable {
    case notDetermined
    case denied
    case writeOnly
    case fullAccess
}

/// One of the person's calendars, such as Home or Work.
struct AppleCalendarInfo: Identifiable, Hashable {
    let id: String
    let title: String
    let color: Color
}

/// An event from Apple Calendar, read to show on the Bikram Sambat grid.
struct AppleCalendarEvent: Identifiable, Hashable {
    let id: String
    let title: String
    let calendarID: String
    let color: Color
    let start: Date
    let end: Date
    let isAllDay: Bool
    var location: String?
    var notes: String?
    /// EventKit's identifier, to read the rest of the event when it's opened.
    var eventIdentifier: String?
}

/// What an Apple Calendar event's popover shows beyond the month grid's chip,
/// read only when it opens.
struct AppleEventDetails: Hashable {
    var url: URL?
    var recurrence: EventRecurrence?
    /// Seconds before the start, as positive numbers.
    var alertsBefore: [TimeInterval] = []
    var attendees: [EventAttendee] = []
}

struct EventRecurrence: Hashable {
    enum Frequency { case daily, weekly, monthly, yearly }
    let frequency: Frequency
    var interval = 1
}

struct EventAttendee: Hashable {
    enum Response { case accepted, declined, tentative, pending }
    let name: String
    let response: Response
}

/// Where events come from: EventKit in the app, a fake in tests.
protocol AppleCalendarSource: AnyObject {
    var access: CalendarAccess { get }
    /// Posted when the calendars or their events change.
    var changeNotification: Notification.Name { get }
    func requestFullAccess() async -> Bool
    func calendars() -> [AppleCalendarInfo]
    func events(from start: Date, to end: Date, calendarIDs: Set<String>) -> [AppleCalendarEvent]
    /// Repeat, alerts, people and link for `event`, or nil when EventKit no longer has it.
    func details(of event: AppleCalendarEvent) -> AppleEventDetails?
    /// NepalKit's copies in the NepalKit calendar between `start` and `end`; none
    /// when there is no NepalKit calendar yet.
    func copies(from start: Date, to end: Date) -> [SavedCopy]
    /// Saves `copy` in the NepalKit calendar, making the calendar the first time.
    func save(_ copy: CalendarCopy) throws
    func removeCopy(_ id: String) throws
    /// Adds an all-day event to the person's default calendar.
    func add(_ event: CalendarEvent) throws
}
