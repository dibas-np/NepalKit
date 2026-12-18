// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import SwiftUI
import Testing
@testable import NepalKit

final class FakeCalendarSource: AppleCalendarSource {
    var access: CalendarAccess
    var grantsAccess = true
    var stored: [AppleCalendarInfo] = [
        AppleCalendarInfo(id: "home", title: "Home", color: .blue),
        AppleCalendarInfo(id: "work", title: "Work", color: .green),
    ]
    var storedEvents: [AppleCalendarEvent] = []
    var storedDetails: [String: AppleEventDetails] = [:]
    private(set) var requestedIDs: [Set<String>] = []
    private(set) var added: [CalendarEvent] = []
    var addFails = false
    static let changed = Notification.Name("FakeCalendarSourceChanged")

    init(access: CalendarAccess = .fullAccess) {
        self.access = access
    }

    var changeNotification: Notification.Name { Self.changed }

    func requestFullAccess() async -> Bool {
        access = grantsAccess ? .fullAccess : .denied
        return grantsAccess
    }

    func calendars() -> [AppleCalendarInfo] { stored }

    func add(_ event: CalendarEvent) throws {
        if addFails { throw CocoaError(.fileWriteUnknown) }
        added.append(event)
    }

    func events(from start: Date, to end: Date, calendarIDs: Set<String>) -> [AppleCalendarEvent] {
        requestedIDs.append(calendarIDs)
        return storedEvents.filter { calendarIDs.contains($0.calendarID) && $0.end > start && $0.start < end }
    }

    func details(of event: AppleCalendarEvent) -> AppleEventDetails? { storedDetails[event.id] }

    var savedCopies: [SavedCopy] = []
    private(set) var copyWrites = 0

    func copies(from start: Date, to end: Date) -> [SavedCopy] { savedCopies }

    func save(_ copy: CalendarCopy) throws {
        copyWrites += 1
        savedCopies.append(SavedCopy(id: "copy \(copyWrites)", copy: copy))
    }

    func removeCopy(_ id: String) throws {
        copyWrites += 1
        savedCopies.removeAll { $0.id == id }
    }
}

@MainActor
struct AppleCalendarModelTests {
    private let scratch = ScratchDefaults()

    private func instant(_ day: Int, _ hour: Int, _ minute: Int = 0) throws -> Date {
        try TestDates.utc(2026, 12, day, hour, minute)
    }

    private func event(
        _ title: String, calendar: String = "home", from start: Date, to end: Date, allDay: Bool = false
    ) -> AppleCalendarEvent {
        AppleCalendarEvent(
            id: title, title: title, calendarID: calendar, color: calendar == "home" ? .blue : .green,
            start: start, end: end, isAllDay: allDay
        )
    }

    private let december = (first: GregorianDate(year: 2026, month: 12, day: 1), last: GregorianDate(year: 2026, month: 12, day: 31))

    @Test func eventsLandOnTheirDaysInTheGridsTimeZone() throws {
        let source = FakeCalendarSource()
        source.storedEvents = [event("Call", from: try instant(16, 20), to: try instant(16, 21))]
        let model = AppleCalendarModel(source: source)

        model.load(from: december.first, through: december.last, timeZone: .nepal)
        #expect(model.events(on: GregorianDate(year: 2026, month: 12, day: 17)).map(\.title) == ["Call"])
        model.load(from: december.first, through: december.last, timeZone: .gmt)
        #expect(model.events(on: GregorianDate(year: 2026, month: 12, day: 16)).map(\.title) == ["Call"])
    }

    @Test func aMultiDayEventShowsOnEachDayItCoversAndAllDayComesFirst() throws {
        let source = FakeCalendarSource()
        source.storedEvents = [
            event("Lunch", from: try instant(11, 12), to: try instant(11, 13)),
            event("Trip", from: try instant(10, 0), to: try instant(13, 0), allDay: true),
        ]
        let model = AppleCalendarModel(source: source, macZone: .gmt)
        model.load(from: december.first, through: december.last, timeZone: .gmt)

        #expect((10...12).map { model.events(on: GregorianDate(year: 2026, month: 12, day: $0)).map(\.title) } == [
            ["Trip"], ["Trip", "Lunch"], ["Trip"],
        ])
        #expect(model.events(on: GregorianDate(year: 2026, month: 12, day: 13)).isEmpty)
    }

    @Test func anAllDayEventKeepsTheMacsDaysWhenTheGridShowsNepal() throws {
        let newYork = try #require(TimeZone(identifier: "America/New_York"))
        let start = try #require(CalendarTimeLayout.midnight(GregorianDate(year: 2026, month: 12, day: 10), in: newYork))
        let trip = event("Trip", from: start, to: start.addingTimeInterval(2 * 86_400), allDay: true)

        #expect(AppleCalendarModel.days(of: trip, in: .nepal, macZone: newYork) == [
            GregorianDate(year: 2026, month: 12, day: 10), GregorianDate(year: 2026, month: 12, day: 11),
        ])
    }

    @Test func aZeroLengthEventKeepsItsDayAndALongOneIsCapped() throws {
        let start = try instant(5, 9)
        #expect(AppleCalendarModel.days(of: event("Ping", from: start, to: start), in: .gmt) == [GregorianDate(year: 2026, month: 12, day: 5)])
        let year = event("Year", from: start, to: start.addingTimeInterval(400 * 86_400))
        #expect(AppleCalendarModel.days(of: year, in: .gmt).count == AppleCalendarModel.longestSpan)
    }

    @Test func hiddenCalendarsAreLeftOutAndRemembered() throws {
        let source = FakeCalendarSource()
        source.storedEvents = [
            event("Home thing", from: try instant(3, 9), to: try instant(3, 10)),
            event("Work thing", calendar: "work", from: try instant(3, 11), to: try instant(3, 12)),
        ]
        let store = SettingsStore(defaults: try scratch.make())
        let model = AppleCalendarModel(source: source, store: store)
        model.load(from: december.first, through: december.last, timeZone: .gmt)
        let work = try #require(model.calendars.last)

        model.setShown(false, for: work)

        #expect(!model.isShown(work))
        #expect(model.events(on: GregorianDate(year: 2026, month: 12, day: 3)).map(\.title) == ["Home thing"])
        #expect(store.hiddenCalendarIDs == ["work"])
        #expect(AppleCalendarModel(source: source, store: store).hiddenCalendarIDs == ["work"])

        model.setShown(true, for: work)
        #expect(model.events(on: GregorianDate(year: 2026, month: 12, day: 3)).count == 2)
        #expect(store.hiddenCalendarIDs.isEmpty)
    }

    @Test func withoutAccessNothingIsReadUntilItIsGranted() async throws {
        let source = FakeCalendarSource(access: .notDetermined)
        source.storedEvents = [event("Call", from: try instant(3, 9), to: try instant(3, 10))]
        let model = AppleCalendarModel(source: source)
        model.load(from: december.first, through: december.last, timeZone: .gmt)
        #expect(!model.canRead && model.calendars.isEmpty && model.eventsByDay.isEmpty)
        #expect(source.requestedIDs.isEmpty)

        await model.requestAccess()

        #expect(model.access == .fullAccess)
        #expect(model.events(on: GregorianDate(year: 2026, month: 12, day: 3)).map(\.title) == ["Call"])
    }

    @Test func aRefusalLeavesTheCalendarEmpty() async {
        let source = FakeCalendarSource(access: .notDetermined)
        source.grantsAccess = false
        let model = AppleCalendarModel(source: source)
        await model.requestAccess()
        #expect(model.access == .denied && model.calendars.isEmpty)
    }

    @Test func aChangeInAppleCalendarReloads() async throws {
        let source = FakeCalendarSource()
        let center = NotificationCenter()
        let model = AppleCalendarModel(source: source, notifications: center)
        model.load(from: december.first, through: december.last, timeZone: .gmt)
        let watcher = Task { await model.watchChanges() }
        defer { watcher.cancel() }

        source.storedEvents = [event("New", from: try instant(8, 9), to: try instant(8, 10))]
        // Posted until the watcher has subscribed and read it, however long that takes.
        for _ in 0..<200 where model.eventsByDay.isEmpty {
            center.post(name: FakeCalendarSource.changed, object: nil)
            try await Task.sleep(for: .milliseconds(10))
        }

        #expect(model.events(on: GregorianDate(year: 2026, month: 12, day: 8)).map(\.title) == ["New"])
    }

    private let dashami = CalendarEvent(title: "Vijaya Dashami", notes: "4 Kartik 2083", date: GregorianDate(year: 2026, month: 10, day: 21))

    @Test func addingAsksForAccessOnceThenWrites() async {
        let source = FakeCalendarSource(access: .notDetermined)
        let model = AppleCalendarModel(source: source)
        var announced: [String] = []

        #expect(await model.add(dashami) { announced.append($0) } == .added)

        #expect(source.added == [dashami])
        #expect(model.access == .fullAccess)
        #expect(announced == [Strings.addedToCalendar])
    }

    @Test func writeOnlyAccessIsEnoughToAdd() async {
        let source = FakeCalendarSource(access: .writeOnly)
        #expect(await AppleCalendarModel(source: source).add(dashami) { _ in } == .added)
        #expect(source.added.count == 1)
    }

    @Test func refusedAccessOrAFailedSaveIsReported() async {
        let refused = FakeCalendarSource(access: .notDetermined)
        refused.grantsAccess = false
        var announced: [String] = []
        #expect(await AppleCalendarModel(source: refused).add(dashami) { announced.append($0) } == .notAllowed)
        #expect(refused.added.isEmpty)

        let failing = FakeCalendarSource()
        failing.addFails = true
        #expect(await AppleCalendarModel(source: failing).add(dashami) { announced.append($0) } == .failed)
        #expect(announced == [Strings.addToCalendarNotAllowed, Strings.addToCalendarFailed])
    }

    @Test func timesReadAsAllDayOrAStartAndEnd() throws {
        let allDay = event("Trip", from: try instant(10, 0), to: try instant(11, 0), allDay: true)
        #expect(AppleCalendarModel.timeText(for: allDay, in: .gmt) == "All day")
        let call = event("Call", from: try instant(10, 9), to: try instant(10, 10, 30))
        let text = AppleCalendarModel.timeText(for: call, in: .gmt)
        #expect(text.contains("9:00") && text.contains("10:30") && text.contains("–"))
    }

    @Test func theCalendarWindowShowsEventsAsChipsInTheirCalendarsColour() throws {
        let source = FakeCalendarSource()
        let grid = try MonthGridModel.kartik2083()
        let firstDay = try #require(grid.weeks.joined().compactMap { $0 }.first { $0.bikramSambat.day == 2 })
        let noon = try #require(Calendar(identifier: .gregorian).date(from: DateComponents(
            timeZone: .nepal, year: firstDay.gregorian.year, month: firstDay.gregorian.month, day: firstDay.gregorian.day, hour: 12
        )))
        source.storedEvents = [event("Dinner", calendar: "work", from: noon, to: noon.addingTimeInterval(3600))]
        let model = CalendarWindowModel(grid: grid, appleCalendar: AppleCalendarModel(source: source))

        model.loadEvents()

        let chips = model.chips(for: firstDay, settings: DisplaySettings(digits: .latin, monthNames: .transliterated))
        #expect(chips.shown.last?.title == "Dinner" && chips.shown.last?.kind == .appleCalendar(.green))
        #expect(ObservanceKind.appleCalendar(.green).color == .green)
    }
}
