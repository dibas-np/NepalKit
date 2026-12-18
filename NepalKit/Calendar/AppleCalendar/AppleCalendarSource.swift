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
}

/// Where events come from: EventKit in the app, a fake in tests.
protocol AppleCalendarSource: AnyObject {
    var access: CalendarAccess { get }
    /// Posted when the calendars or their events change.
    var changeNotification: Notification.Name { get }
    func requestFullAccess() async -> Bool
    func calendars() -> [AppleCalendarInfo]
    func events(from start: Date, to end: Date, calendarIDs: Set<String>) -> [AppleCalendarEvent]
    /// Adds an all-day event to the person's default calendar.
    func add(_ event: CalendarEvent) throws
}
