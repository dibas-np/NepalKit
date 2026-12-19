// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import CoreData
import Foundation
import NepalKitCore
import NepalKitStore
import SwiftData
import Testing
@testable import NepalKit

@MainActor
struct PersonalEventsTests {
    private let latin = DisplaySettings(digits: .latin, monthNames: .transliterated)
    private let poush6 = BikramSambatDate(year: 2083, month: 9, day: 6)

    private func events() throws -> PersonalEventsModel {
        PersonalEventsModel(container: try LocalStore.container(inMemory: true))
    }

    @Test func aDraftStartsOnTheDatesOwnTithiAndFollowsTheDate() throws {
        var draft = EventDraft(date: poush6, title: "  Hajurba  ", repeats: .yearlyOnTithi)
        let own = try #require(LunarDay(poush6))
        #expect(draft.lunarDay == own)
        #expect(draft.trimmedTitle == "Hajurba")
        draft.date = BikramSambatDate(year: 2083, month: 7, day: 4)
        #expect(draft.lunarDay == LunarDay(month: 6, tithi: try #require(Tithi(paksha: .shukla, day: 10))))
        #expect(draft.isValid())
        draft.title = " "
        #expect(!draft.isValid())
    }

    @Test func theSheetShowsTheNextThreeDates() throws {
        let draft = EventDraft(date: BikramSambatDate(year: 2083, month: 1, day: 18), title: "Purnima", repeats: .monthlyOnTithi)
        let dates = draft.nextDates(from: BikramSambatDate(year: 2083, month: 1, day: 18))
        #expect(dates.count == 3)
        #expect(dates.first == BikramSambatDate(year: 2083, month: 1, day: 18))
        let once = EventDraft(date: poush6, title: "Exam")
        #expect(once.nextDates(from: BikramSambatDate(year: 2083, month: 9, day: 1)) == [poush6])
        #expect(!draft.datesStopAtRangeEnd(from: BikramSambatDate(year: 2083, month: 1, day: 18)))
        #expect(!once.datesStopAtRangeEnd(from: BikramSambatDate(year: 2083, month: 9, day: 1)))
        let late = EventDraft(date: BikramSambatDate(year: 2084, month: 6, day: 1), title: "Late", repeats: .yearlyOnDate)
        #expect(late.datesStopAtRangeEnd(from: BikramSambatDate(year: 2084, month: 6, day: 1)))
    }

    @Test func aSavedEventKeepsItsRuleAlertAndWatchChoice() throws {
        var draft = EventDraft(date: poush6, title: "Hajurba", repeats: .yearlyOnTithi)
        draft.alert = .twoDaysBefore
        draft.showsOnWatch = false
        let event = draft.makeEvent()
        #expect(event.repeats == .yearlyOnTithi)
        #expect(event.alertDaysBefore == 2)
        #expect(!event.showsOnWatch)
        #expect(event.lunarDay == draft.lunarDay)
        draft.repeats = .yearlyOnDate
        #expect(draft.makeEvent().lunarDay == nil)
    }

    @Test func eventsAreSavedPlacedOnTheGridAndDeleted() throws {
        let model = try events()
        model.load(from: BikramSambatDate(year: 2083, month: 8, day: 27), through: BikramSambatDate(year: 2083, month: 10, day: 7))
        let event = model.add(EventDraft(date: poush6, title: "Exam"))
        model.add(EventDraft(date: BikramSambatDate(year: 2083, month: 1, day: 18), title: "Purnima", repeats: .monthlyOnTithi))
        #expect(model.events.count == 2)
        #expect(model.events(on: poush6).map(\.title) == ["Exam"])
        let purnimas = model.eventsByDay.filter { $0.value.contains { $0.title == "Purnima" } }
        #expect((1 ... 2).contains(purnimas.count))
        model.delete(event)
        #expect(model.events(on: poush6).isEmpty)
        #expect(model.events.count == 1)
    }

    @Test func eventsFromAnotherDeviceAppearWhenICloudBringsThem() async throws {
        let container = try LocalStore.container(inMemory: true)
        let model = PersonalEventsModel(container: container)
        let other = ModelContext(container)
        other.insert(PersonalEvent(title: "Exam", date: poush6))
        try other.save()
        #expect(model.events.isEmpty)
        for _ in 0 ..< 200 where model.events.isEmpty {
            NotificationCenter.default.post(name: .NSPersistentStoreRemoteChange, object: nil)
            await Task.yield()
        }
        #expect(model.events.map(\.title) == ["Exam"])
    }

    @Test func theCalendarShowsEventsInPurpleAndAddsThemToAppleCalendar() async throws {
        let personal = try events()
        let source = FakeCalendarSource()
        let grid = try MonthGridModel.kartik2083()
        let model = CalendarWindowModel(grid: grid, appleCalendar: AppleCalendarModel(source: source), personalEvents: personal)
        var draft = model.newEventDraft()
        #expect(draft.date == BikramSambatDate(year: 2083, month: 7, day: 1))
        draft.title = "Puja"
        draft.addsToAppleCalendar = true
        draft.repeats = .yearlyOnDate

        await model.addEvent(draft, settings: latin)
        model.loadEvents()

        let day = try grid.shownDay(1)
        #expect(model.allDayChips(for: day, settings: latin).contains { $0.title == "Puja" && $0.kind == .personalEvent })
        #expect(ObservanceKind.personalEvent.color == .purple)
        #expect(personal.events.first?.showsInAppleCalendar == true, "the NepalKit calendar keeps it from here")
        #expect(source.added.isEmpty)
    }

    @Test func quickAddReadsTheDateAndTheTitle() throws {
        let today = BikramSambatDate(year: 2083, month: 9, day: 1)
        let birthday = try #require(QuickAdd.parse("Hajurba's birthday Kartik 4", today: today))
        #expect(birthday.date == BikramSambatDate(year: 2083, month: 7, day: 4))
        #expect(birthday.trimmedTitle == "Hajurba's birthday")
        #expect(birthday.repeats == .yearlyOnTithi)
        let dentist = try #require(QuickAdd.parse("Dentist 21 October 2026", today: today))
        #expect(dentist.date == BikramSambatDate(year: 2083, month: 7, day: 4))
        #expect(dentist.trimmedTitle == "Dentist" && dentist.repeats == .never)
        let tomorrow = try #require(QuickAdd.parse("Call Didi tomorrow", today: today))
        #expect(tomorrow.date == BikramSambatDate(year: 2083, month: 9, day: 2))
        #expect(tomorrow.trimmedTitle == "Call Didi")
        #expect(QuickAdd.parse("Just words", today: today) == nil)
    }

    @Test func alertsHaveTitlesAndDays() {
        #expect(EventAlert.allCases.map(\.daysBefore) == [nil, 0, 1, 2, 7])
        #expect(EventAlert(daysBefore: 2) == .twoDaysBefore)
        #expect(EventAlert(daysBefore: 5) == EventAlert.none)
        #expect(EventAlert(daysBefore: nil) == EventAlert.none)
        #expect(Set(EventAlert.allCases.map(\.title)).count == EventAlert.allCases.count)
        #expect(EventAlert.allCases.map(\.id) == EventAlert.allCases)
        #expect(Strings.repeatTitle(.yearlyOnDate, date: poush6, settings: latin) == "Every year on 6 Poush")
        #expect(Strings.understoodAs("", "6 Poush 2083") == "Understood as 6 Poush 2083")
    }
}
