// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Accessibility
import Foundation
import NepalKitCore
import NepalKitStore
import Observation

/// The person's Apple Calendar events for the days the calendar window shows,
/// and which of their calendars to show.
@MainActor
@Observable
final class AppleCalendarModel {
    private(set) var access: CalendarAccess
    private(set) var calendars: [AppleCalendarInfo] = []
    private(set) var hiddenCalendarIDs: Set<String>
    private(set) var eventsByDay: [GregorianDate: [AppleCalendarEvent]] = [:]
    /// Moves when Apple Calendar's events, the access to them or the calendars
    /// shown change, but not when another range of days is loaded, so what
    /// follows the calendar itself (the reminders) isn't redone on every page.
    private(set) var revision = 0

    /// An event shows on at most this many days.
    static let longestSpan = 62
    static let privacySettingsURL = URL(string: "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_Calendars")!

    private let source: any AppleCalendarSource
    private let store: SettingsStore?
    private let notifications: NotificationCenter
    @ObservationIgnored private var loaded: LoadedDays?

    private struct LoadedDays {
        let first: GregorianDate
        let last: GregorianDate
        let timeZone: TimeZone
    }

    init(source: any AppleCalendarSource, store: SettingsStore? = nil, notifications: NotificationCenter = .default) {
        self.source = source
        self.store = store
        self.notifications = notifications
        access = source.access
        hiddenCalendarIDs = store?.hiddenCalendarIDs ?? []
    }

    var canRead: Bool { access == .fullAccess }

    func requestAccess() async {
        _ = await source.requestFullAccess()
        access = source.access
        revision += 1
        reload()
    }

    enum AddOutcome: Equatable {
        case added
        case notAllowed
        case failed
    }

    /// Brings the NepalKit calendar's copies in line with `wanted`, asking for
    /// access the first time something is wanted. Returns how many it changed.
    @discardableResult
    func syncCopies(_ wanted: [CalendarCopy], marked: [PersonalEvent], today: GregorianDate, timeZone: TimeZone) async -> Int {
        if access == .notDetermined, !wanted.isEmpty {
            _ = await source.requestFullAccess()
            access = source.access
        }
        guard canRead,
              let start = today.advanced(byDays: -CalendarCopies.horizonDays).flatMap({ CalendarTimeLayout.midnight($0, in: timeZone) }),
              let end = today.advanced(byDays: CalendarCopies.horizonDays + 2).flatMap({ CalendarTimeLayout.midnight($0, in: timeZone) })
        else { return 0 }
        let changes = CalendarCopies.changes(wanted: wanted, saved: source.copies(from: start, to: end), today: today, marked: marked)
        var changed = 0
        for id in changes.remove where (try? source.removeCopy(id)) != nil { changed += 1 }
        for copy in changes.add where (try? source.save(copy)) != nil { changed += 1 }
        return changed
    }

    /// Repeat, alerts, people and link for `event`, read when its popover opens.
    func details(of event: AppleCalendarEvent) -> AppleEventDetails? {
        source.details(of: event)
    }

    /// Adds `event` to Apple Calendar, asking for access the first time, and
    /// says how it went, aloud too for VoiceOver.
    func add(
        _ event: CalendarEvent,
        announce: (String) -> Void = { AccessibilityNotification.Announcement($0).post() }
    ) async -> AddOutcome {
        if access == .notDetermined {
            _ = await source.requestFullAccess()
            access = source.access
        }
        let outcome: AddOutcome
        if access == .fullAccess || access == .writeOnly {
            outcome = (try? source.add(event)) == nil ? .failed : .added
        } else {
            outcome = .notAllowed
        }
        revision += 1
        reload()
        announce(Self.message(for: outcome))
        return outcome
    }

    static func message(for outcome: AddOutcome) -> String {
        switch outcome {
        case .added: Strings.addedToCalendar
        case .notAllowed: Strings.addToCalendarNotAllowed
        case .failed: Strings.addToCalendarFailed
        }
    }

    func isShown(_ calendar: AppleCalendarInfo) -> Bool {
        !hiddenCalendarIDs.contains(calendar.id)
    }

    func setShown(_ shown: Bool, for calendar: AppleCalendarInfo) {
        if shown {
            hiddenCalendarIDs.remove(calendar.id)
        } else {
            hiddenCalendarIDs.insert(calendar.id)
        }
        store?.hiddenCalendarIDs = hiddenCalendarIDs
        revision += 1
        reload()
    }

    /// Reads the events from `first` through `last`, days in `timeZone`.
    func load(from first: GregorianDate, through last: GregorianDate, timeZone: TimeZone) {
        loaded = LoadedDays(first: first, last: last, timeZone: timeZone)
        reload()
    }

    func events(on day: GregorianDate) -> [AppleCalendarEvent] {
        eventsByDay[day] ?? []
    }

    /// Reloads whenever Apple Calendar changes, until the task is cancelled.
    func watchChanges() async {
        for await _ in notifications.notifications(named: source.changeNotification).map({ _ in () }) {
            access = source.access
            revision += 1
            reload()
        }
    }

    private func reload() {
        Performance.measure("Apple Calendar reload") { readCalendar() }
    }

    private func readCalendar() {
        guard canRead else {
            calendars = []
            eventsByDay = [:]
            return
        }
        calendars = source.calendars()
        guard let loaded else { return }
        eventsByDay = events(from: loaded.first, through: loaded.last, timeZone: loaded.timeZone)
    }

    /// The shown calendars' events on each of `count` days from `first`, read now.
    func events(from first: GregorianDate, days count: Int, timeZone: TimeZone) -> [GregorianDate: [AppleCalendarEvent]] {
        guard canRead, count > 0, let last = first.advanced(byDays: count - 1) else { return [:] }
        return events(from: first, through: last, timeZone: timeZone)
    }

    private func events(from first: GregorianDate, through last: GregorianDate, timeZone: TimeZone) -> [GregorianDate: [AppleCalendarEvent]] {
        guard let start = CalendarTimeLayout.midnight(first, in: timeZone),
              let end = last.advanced(byDays: 1).flatMap({ CalendarTimeLayout.midnight($0, in: timeZone) })
        else { return [:] }
        let shownIDs = Set(source.calendars().map(\.id)).subtracting(hiddenCalendarIDs)
        var byDay: [GregorianDate: [AppleCalendarEvent]] = [:]
        for event in source.events(from: start, to: end, calendarIDs: shownIDs) {
            for day in Self.days(of: event, in: timeZone) where day >= first && day <= last {
                byDay[day, default: []].append(event)
            }
        }
        return byDay.mapValues { $0.sorted { ($0.isAllDay ? 0 : 1, $0.start) < ($1.isAllDay ? 0 : 1, $1.start) } }
    }

    /// The days an event covers, in `timeZone`. Its end is exclusive.
    static func days(of event: AppleCalendarEvent, in timeZone: TimeZone) -> [GregorianDate] {
        guard let first = GregorianDate.today(now: event.start, timeZone: timeZone) else { return [] }
        let lastInstant = max(event.start, event.end.addingTimeInterval(-1))
        guard let last = GregorianDate.today(now: lastInstant, timeZone: timeZone) else { return [first] }
        var days = [first]
        while let next = days.last?.advanced(byDays: 1), next <= last, days.count < longestSpan {
            days.append(next)
        }
        return days
    }

    /// "All day", or the event's start and end times in `timeZone`.
    static func timeText(for event: AppleCalendarEvent, in timeZone: TimeZone) -> String {
        guard !event.isAllDay else { return Strings.allDay }
        let style = Date.FormatStyle(date: .omitted, time: .shortened, timeZone: timeZone)
        return "\(event.start.formatted(style)) – \(event.end.formatted(style))"
    }
}
