// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore
import Testing
@testable import NepalKit

@MainActor
struct DailyBriefTests {
    private let latin = DisplaySettings(digits: .latin, monthNames: .transliterated)
    private let scratch = ScratchDefaults()
    private let poush = { (day: Int) in BikramSambatDate(year: 2083, month: 9, day: day) }

    private func brief(_ day: BikramSambatDate, events: [PersonalEvent] = [], apple: [AppleCalendarEvent] = []) -> DailyBrief? {
        DailyBrief(day, events: events, appleEvents: apple, timeZone: .nepal, settings: latin, dataset: AppData.dataset,
                   festivals: .panchanga, holidays: .gazette)
    }

    private func meeting(_ title: String, hour: Int) throws -> AppleCalendarEvent {
        let start = try TestDates.utc(2026, 12, 25, hour, 0)
        return AppleCalendarEvent(id: title, title: title, calendarID: "home", color: .blue, start: start,
                                  end: start.addingTimeInterval(3600), isAllDay: false)
    }

    @Test func theTitleIsTheDayAndItsTithi() throws {
        let brief = try #require(brief(poush(1)))
        #expect(brief.title.hasPrefix("Wednesday · 1 Poush · "))
        let tithi = try #require(DayPanchang(poush(1), in: AppData.dataset)).tithi.fullName(style: .transliterated)
        #expect(brief.title.hasSuffix(tithi))
        #expect(brief.lines.last?.hasSuffix("days") == true)
    }

    @Test func aHolidayYourEventsAndYourCalendarComeFirst() throws {
        let container = try LocalStore.container(inMemory: true)
        let wedding = PersonalEvent(title: "Wedding", date: poush(10))
        container.mainContext.insert(wedding)
        let apple = try (3 ..< 8).map { try meeting("Meeting \($0)", hour: $0) }
        let brief = try #require(brief(poush(10), events: [wedding], apple: apple))
        // 10 Poush 2083 is Christmas, a public holiday.
        #expect(brief.lines.first == "Public holiday: Christmas")
        #expect(brief.lines.count == DailyBrief.lineLimit)
        #expect(brief.lines[1] == "Wedding")
        #expect(brief.lines[2].hasSuffix("Meeting 3"))
        #expect(brief.body == brief.lines.joined(separator: "\n"))
        #expect(Strings.briefHoliday("") == "Public holiday")
        #expect(Strings.briefMoreEvents(2, digits: .devanagari) == "and २ more")
        #expect(Strings.briefNext("Maghe Sankranti", days: 1, digits: .latin) == "Maghe Sankranti tomorrow")
    }

    @Test func eachMorningOfTheWeekHasABriefWhenAskedFor() throws {
        let now = try TestDates.utc(2026, 12, 16, 0, 15)
        var planner = ReminderPlanner(remindsHolidays: false, remindsFestivals: false, remindsBirthdays: false)
        #expect(planner.plan(events: [], now: now, timeZone: .nepal, settings: latin).isEmpty)
        planner.briefMinute = 7 * 60 + 30
        planner.briefTimeZone = .nepal
        let plan = planner.plan(events: [], now: now, timeZone: .nepal, settings: latin)
        #expect(plan.count == ReminderPlanner.briefDays)
        #expect(plan.allSatisfy { $0.category == .brief })
        // 7:30 on 16 December in Nepal is 1:45 UTC.
        #expect(plan.first?.fireDate == (try TestDates.utc(2026, 12, 16, 1, 45)))
        #expect(plan.first?.id == "brief-2083-9-1")
        // On a Mac in New York keeping Nepal's day, 7:30 is 7:30 on the Mac's clock.
        planner.briefTimeZone = try #require(TimeZone(identifier: "America/New_York"))
        let away = planner.plan(events: [], now: now, timeZone: .nepal, settings: latin)
        #expect(away.first?.fireDate == (try TestDates.utc(2026, 12, 16, 12, 30)))
    }

    @Test func theSwitchAndTimeAreSavedAndTheBriefReadsYourCalendar() async throws {
        let store = SettingsStore(defaults: try scratch.make())
        let source = FakeCalendarSource()
        source.storedEvents = [try meeting("Standup", hour: 3)]
        let scheduler = FakeReminderScheduler()
        scheduler.answered = true
        let model = RemindersModel(
            scheduler: scheduler, settings: DisplaySettingsModel(store: store), store: store,
            appleCalendar: AppleCalendarModel(source: source)
        )
        #expect(!model.remindsDailyBrief && model.dailyBriefMinute == 7 * 60)
        model.remindsDailyBrief = true
        model.dailyBriefTime = Calendar.current.startOfDay(for: .now).addingTimeInterval(8 * 3600 + 15 * 60)
        #expect(model.dailyBriefMinute == 8 * 60 + 15 && store.dailyBriefMinute == 8 * 60 + 15 && store.remindsDailyBrief)
        #expect(Calendar.current.dateComponents([.hour, .minute], from: model.dailyBriefTime).hour == 8)
        await model.reschedule(now: try TestDates.utc(2026, 12, 25, 0, 0))
        let christmas = try #require(model.scheduled.first { $0.id == "brief-2083-9-10" })
        #expect(christmas.body.contains("Standup"))
    }
}
