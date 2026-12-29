// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore
import Testing
@testable import NepalKit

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
        #expect(events[sixth.gregorian]?.first?.item == own.events.first.map(CalendarItem.personal))
        #expect(apple.eventsByDay.isEmpty, "the window's loaded days stay as they were")
        #expect(own.eventsByDay.isEmpty)
    }

    @Test func todayListsAllDayEventsThenTheRestByTime() throws {
        let start = try TestDates.utc(2026, 10, 18, 4, 0)
        let source = FakeCalendarSource()
        source.storedEvents = [0, 1].map { day in
            AppleCalendarEvent(id: "\(day)", title: "Call \(day)", calendarID: "home", color: .blue,
                               start: start.addingTimeInterval(Double(day) * 86_400),
                               end: start.addingTimeInterval(Double(day) * 86_400 + 3600), isAllDay: false)
        }
        let own = PersonalEventsModel(container: try LocalStore.container(inMemory: true))
        let kartik1 = BikramSambatDate(year: 2083, month: 7, day: 1)
        own.add(EventDraft(date: kartik1, title: "Puja"))
        own.add(EventDraft(date: BikramSambatDate(year: 2083, month: 7, day: 2), title: "Exam"))

        let events = MonthGridEvent.events(
            on: kartik1, GregorianDate(year: 2026, month: 10, day: 18), in: .nepal, apple: AppleCalendarModel(source: source), personal: own
        )
        #expect(events.map(\.title) == ["Puja", "Call 0"])
    }

    @Test func withoutCalendarsThereAreNoMarks() throws {
        #expect(try MonthGridModel.kartik2083().events(apple: nil, personal: nil).isEmpty)
        #expect(Strings.eventCount(1) == "1 event" && Strings.eventCount(3) == "3 events")
    }
}
