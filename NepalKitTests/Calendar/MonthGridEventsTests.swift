// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore
import Testing
@testable import NepalKit

/// The popover's month marks Apple Calendar's events and the person's own.
@MainActor
struct MonthGridEventsTests {
    @Test func eventsLandOnTheirDaysWithoutMovingTheWindowsDays() throws {
        let grid = try MonthGridModel.kartik2083()
        let start = try TestDates.utc(2026, 10, 23, 18, 15)
        let source = FakeCalendarSource()
        source.storedEvents = [
            AppleCalendarEvent(id: "dinner", title: "Dinner", calendarID: "home", color: .blue, start: start,
                               end: start.addingTimeInterval(3600), isAllDay: false),
        ]
        let apple = AppleCalendarModel(source: source)
        let own = PersonalEventsModel(container: try LocalStore.container(inMemory: true))
        let sixth = try #require(grid.shownDays.first { $0.bikramSambat == BikramSambatDate(year: 2083, month: 7, day: 6) })
        own.add(EventDraft(date: sixth.bikramSambat, title: "Hajurba"))

        let events = grid.events(apple: apple, personal: own)

        let dinner = try #require(events[GregorianDate(year: 2026, month: 10, day: 24)]?.first)
        #expect(dinner.title == "Dinner" && dinner.time != nil)
        #expect(events[sixth.gregorian]?.map(\.title) == ["Hajurba"])
        #expect(events[sixth.gregorian]?.first?.time == nil)
        #expect(apple.eventsByDay.isEmpty, "the window's loaded days stay as they were")
        #expect(own.eventsByDay.isEmpty)
    }

    @Test func withoutCalendarsThereAreNoMarks() throws {
        #expect(try MonthGridModel.kartik2083().events(apple: nil, personal: nil).isEmpty)
        #expect(Strings.eventCount(1) == "1 event" && Strings.eventCount(3) == "3 events")
    }
}
