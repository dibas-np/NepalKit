// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import SwiftUI

enum CalendarAccess: Equatable {
    case notDetermined
    case denied
    case writeOnly
    case fullAccess
}

struct AppleCalendarInfo: Identifiable, Hashable {
    let id: String
    let title: String
    let color: Color
}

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
    var eventIdentifier: String?
}

struct AppleEventDetails: Hashable {
    var url: URL?
    var recurrence: EventRecurrence?
    var alertsBefore: [TimeInterval] = []
    var attendees: [EventAttendee] = []
}

struct AppleEventEdit: Equatable {
    var title: String
    var location: String
    var notes: String
    var daysMoved = 0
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

protocol AppleCalendarSource: AnyObject {
    var access: CalendarAccess { get }
    var changeNotification: Notification.Name { get }
    func requestFullAccess() async -> Bool
    func calendars() -> [AppleCalendarInfo]
    func events(from start: Date, to end: Date, calendarIDs: Set<String>) -> [AppleCalendarEvent]
    func details(of event: AppleCalendarEvent) -> AppleEventDetails?
    func copies(from start: Date, to end: Date) -> [SavedCopy]
    func save(_ copy: CalendarCopy) throws
    func removeCopy(_ id: String) throws
    func canChange(_ event: AppleCalendarEvent) -> Bool
    func change(_ event: AppleCalendarEvent, to edit: AppleEventEdit) throws
    func remove(_ event: AppleCalendarEvent) throws
}
