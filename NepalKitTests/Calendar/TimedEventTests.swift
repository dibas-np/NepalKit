// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore
import Testing
@testable import NepalKit

@MainActor
struct TimedEventTests {
    private let latin = DisplaySettings(digits: .latin, monthNames: .transliterated)
    private let london = TimeZone(identifier: "Europe/London")

    private func day(_ number: Int, month: Int = 7) -> BikramSambatDate { BikramSambatDate(year: 2083, month: month, day: number) }

    private func draft(_ title: String, on date: BikramSambatDate, at minute: Int, for duration: Int = 60, in zone: TimeZone = .nepal) -> EventDraft {
        var draft = EventDraft(date: date, title: title)
        draft.isAllDay = false
        draft.startMinute = minute
        draft.durationMinutes = duration
        draft.timeZone = zone
        return draft
    }

    @Test func movingTheStartKeepsTheLengthAndAnEarlierEndIsTheNextDay() {
        var draft = draft("Call", on: day(9), at: 9 * 60, for: 90)
        #expect(draft.endMinute == 10 * 60 + 30 && !draft.endsNextDay)
        draft.startMinute = 14 * 60
        #expect(draft.endMinute == 15 * 60 + 30)
        draft.endMinute = 13 * 60
        #expect(draft.durationMinutes == 23 * 60 && draft.endsNextDay)
        draft.endMinute = 14 * 60
        #expect(draft.durationMinutes == 0 && !draft.endsNextDay)
    }

    @Test func aTimeAndItsAlertAreSavedAndAnAllDayEventKeepsItsOwnAlert() throws {
        let events = PersonalEventsModel(container: try LocalStore.container(inMemory: true))
        var draft = draft("Call", on: day(9), at: 19 * 60)
        draft.alertMinutesBefore = 30
        let call = events.add(draft)
        #expect(call.alertDaysBefore == nil && call.alertMinutesBefore == 30)
        #expect(EventDraft(call).startMinute == 19 * 60 && EventDraft(call).alertMinutesBefore == 30 && !EventDraft(call).isAllDay)
        draft.isAllDay = true
        events.change(call, to: draft)
        #expect(call.time == nil && call.alertDaysBefore == 1 && call.alertMinutesBefore == nil)
    }

    @Test func timedEventsSitAtTheirHoursAndAllDayOnesAbove() throws {
        let events = PersonalEventsModel(container: try LocalStore.container(inMemory: true))
        let model = CalendarWindowModel(grid: try MonthGridModel.kartik2083(), personalEvents: events)
        let call = events.add(draft("Call", on: day(9), at: 19 * 60))
        events.add(draft("Breakfast", on: day(9), at: 8 * 60))
        events.add(EventDraft(date: day(9), title: "Puja"))
        model.loadEvents()
        let ninth = try model.grid.shownDay(9)
        #expect(events.events(on: day(9)).map(\.title) == ["Puja", "Breakfast", "Call"])
        #expect(model.allDayChips(for: ninth, settings: latin).map(\.title) == ["Puja"])
        #expect(model.timedItems(on: ninth).map(\.title) == ["Breakfast", "Call"])
        #expect(model.chips(for: ninth, settings: latin).shown.count == 3)
        let detail = model.detail(for: .personal(call), on: ninth, settings: latin)
        #expect(detail.schedule.count == 1 && detail.schedule[0].contains("7:00") && detail.schedule[0].contains("8:00"))
        #expect(detail.facts.last == .init(label: Strings.alertLabel, value: "10 minutes before"))

        let rows = MonthGridEvent.events(on: day(9), ninth.gregorian, in: .nepal, apple: nil, personal: events)
        #expect(rows.map(\.title) == ["Puja", "Breakfast", "Call"])
        #expect(rows.first?.time == nil && rows.last?.time?.contains("7:00") == true)
    }

    @Test func anEventPastMidnightShowsOnBothDays() throws {
        let events = PersonalEventsModel(container: try LocalStore.container(inMemory: true))
        let party = events.add(draft("Party", on: day(9), at: 22 * 60, for: 4 * 60))
        let byDay = events.byDay(from: day(1), through: day(30), in: .nepal)
        #expect(Set(byDay.keys) == [day(9), day(10)])
        #expect(party.span(on: day(10), in: .nepal) == party.span(on: day(9), in: .nepal))
        #expect(party.span(on: day(11), in: .nepal) == nil)
        #expect(events.byDay(from: day(10), through: day(12), in: .nepal)[day(10)]?.count == 1, "it began before the first day asked for")
        party.durationMinutes = 2 * 60
        #expect(events.byDay(from: day(1), through: day(30), in: .nepal).keys.count == 1, "ending at midnight isn't the next day")
    }

    @Test func anotherZonesEventShowsOnTheDayItIsHere() throws {
        let london = try #require(london)
        let events = PersonalEventsModel(container: try LocalStore.container(inMemory: true))
        var weekly = draft("Call", on: day(9), at: 21 * 60, in: london)
        weekly.repeats = .yearlyOnDate
        let call = events.add(weekly)
        #expect(Set(events.byDay(from: day(1), through: day(30), in: .nepal).keys) == [day(10)], "9 PM in London is past midnight in Nepal")
        #expect(Set(events.byDay(from: day(1), through: day(30), in: london).keys) == [day(9)])
        #expect(call.span(on: day(10), in: .nepal)?.start == call.time?.span(startingOn: day(9))?.start)
    }

    @Test func anAlertComesBeforeTheStartAndTheBriefSaysTheTime() throws {
        let events = PersonalEventsModel(container: try LocalStore.container(inMemory: true))
        let poush5 = day(5, month: 9)
        var call = draft("Call", on: poush5, at: 19 * 60)
        call.alertMinutesBefore = 30
        events.add(call)
        var quiet = draft("Quiet", on: poush5, at: 8 * 60)
        quiet.alertMinutesBefore = nil
        events.add(quiet)
        let now = try TestDates.utc(2026, 12, 18, 6, 0)
        var planner = ReminderPlanner(remindsHolidays: false, remindsFestivals: false, clockZone: .nepal)
        let plan = planner.plan(events: events.events, now: now, timeZone: .nepal, settings: latin)
        #expect(plan.map(\.title) == ["Call"])
        #expect(plan.first?.fireDate == (try TestDates.utc(2026, 12, 20, 12, 45)))
        #expect(plan.first?.body.hasSuffix("5 Poush 2083") == true && plan.first?.isTimeSensitive == true)

        planner.remindsBirthdays = false
        planner.briefMinute = 7 * 60
        let brief = try #require(planner.plan(events: events.events, now: now, timeZone: .nepal, settings: latin).first { $0.id == "brief-2083-9-5" })
        let lines = brief.body.split(separator: "\n").filter { $0.hasSuffix("Quiet") || $0.hasSuffix("Call") }
        #expect(lines.count == 2 && lines[0].hasSuffix("Quiet") && lines[1].contains("7:00"))
    }

    @Test func appleCalendarsCopyHasTheTimeAndTheMacsDay() throws {
        let london = try #require(london)
        let events = PersonalEventsModel(container: try LocalStore.container(inMemory: true))
        var call = draft("Call", on: day(5, month: 9), at: 2 * 60)
        call.addsToAppleCalendar = true
        let event = events.add(call)
        let today = GregorianDate(year: 2026, month: 12, day: 18)
        let copy = try #require(CalendarCopies.wanted([event], today: today, settings: latin, dataset: AppData.dataset, macZone: london).first)
        #expect(copy.span == event.time?.span(startingOn: event.date))
        #expect(copy.date == GregorianDate(year: 2026, month: 12, day: 19), "2 AM in Nepal is the evening before in London")
    }

    @Test func anEditMovesTheMacsReminder() async throws {
        let scratch = ScratchDefaults()
        let store = SettingsStore(defaults: try scratch.make())
        store.remindsHolidays = false
        store.remindsFestivals = false
        let events = PersonalEventsModel(container: try LocalStore.container(inMemory: true))
        let soon = try #require(GregorianDate.today(timeZone: .nepal)?.advanced(byDays: 3).flatMap { BikramSambatDate($0) })
        let call = events.add(draft("Call", on: soon, at: 19 * 60))
        let scheduler = FakeReminderScheduler()
        _ = await scheduler.requestAuthorization()
        let reminders = RemindersModel(scheduler: scheduler, settings: DisplaySettingsModel(store: store), store: store, personalEvents: events)
        let loop = Task { await reminders.keepScheduled(settle: .zero) }
        defer { loop.cancel() }
        for _ in 0 ..< 300 where reminders.scheduled.isEmpty { try await Task.sleep(for: .milliseconds(10)) }
        let first = try #require(reminders.scheduled.first?.fireDate)

        var edited = EventDraft(call)
        edited.startMinute = 15 * 60
        events.change(call, to: edited)
        for _ in 0 ..< 300 where reminders.scheduled.first?.fireDate == first { try await Task.sleep(for: .milliseconds(10)) }
        #expect(reminders.scheduled.first?.fireDate == first.addingTimeInterval(-4 * 3600))
    }

    @Test func switchingAllDayKeepsAnAlertOnOrOff() {
        var timed = draft("Call", on: day(9), at: 60)
        #expect(EventDraft(timed.makeEvent()).alert == .dayBefore)
        timed.alertMinutesBefore = nil
        #expect(EventDraft(timed.makeEvent()).alert == EventAlert.none)
        var allDay = EventDraft(date: day(9), title: "Puja")
        #expect(EventDraft(allDay.makeEvent()).alertMinutesBefore == 10)
        allDay.alert = .none
        #expect(EventDraft(allDay.makeEvent()).alertMinutesBefore == nil)
    }

    @Test func timesAndZonesHavePlainNames() throws {
        #expect(Strings.timedAlert(nil) == "None" && Strings.timedAlert(0) == "At the start")
        #expect(Strings.timedAlert(60) == "1 hour before" && Strings.timedAlert(24 * 60) == "1 day before")
        #expect(Strings.timeZoneName(.nepal) == "Nepal Time")
        #expect(Strings.timeZoneName(try #require(london)) != "Nepal Time")
    }
}
