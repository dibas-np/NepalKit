// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore
import Testing
@testable import NepalKit

final class FakeReminderScheduler: ReminderScheduling {
    var allows = true
    var answered: Bool?
    private(set) var replaced: [[ReminderRequest]] = []
    private(set) var asked = 0

    func isAuthorized() async -> Bool? { answered }

    func requestAuthorization() async -> Bool {
        asked += 1
        answered = allows
        return allows
    }

    func replace(with requests: [ReminderRequest]) async {
        replaced.append(requests)
    }
}

@MainActor
struct RemindersTests {
    private let latin = DisplaySettings(digits: .latin, monthNames: .transliterated)
    private let scratch = ScratchDefaults()

    private func now() throws -> Date { try TestDates.utc(2026, 12, 16, 0, 15) }

    @Test func holidaysAreRemindedTheEveningBefore() throws {
        let plan = ReminderPlanner(remindsFestivals: false, remindsBirthdays: false, clockZone: .nepal)
            .plan(events: [], now: try now(), timeZone: .nepal, settings: latin)
        let christmas = try #require(plan.first { $0.id == "holiday-2083-9-10" })
        #expect(christmas.title == "Tomorrow is a public holiday")
        #expect(christmas.category == .month)
        #expect(christmas.fireDate == (try TestDates.utc(2026, 12, 24, 12, 15)))
        #expect(christmas.link == AppLink.calendar(BikramSambatDate(year: 2083, month: 9, day: 10)).url)
        #expect(plan.allSatisfy { $0.category == .month })
        #expect(plan.count <= ReminderPlanner.limit)
        #expect(plan.map(\.fireDate) == plan.map(\.fireDate).sorted())
    }

    @Test func onlyFollowedFestivalsAreRemindedTwoDaysBefore() throws {
        var planner = ReminderPlanner(remindsHolidays: false, remindsBirthdays: false, clockZone: .nepal)
        #expect(planner.plan(events: [], now: try now(), timeZone: .nepal, settings: latin).isEmpty)
        planner.followedFestivals = ["Maghe Sankranti"]
        let plan = planner.plan(events: [], now: try now(), timeZone: .nepal, settings: latin)
        let maghe = try #require(plan.first)
        #expect(maghe.title == "Maghe Sankranti in 2 days")
        #expect(maghe.category == .festivals)
        #expect(maghe.fireDate == (try TestDates.utc(2027, 1, 13, 3, 15)))
    }

    @Test func yourEventsAreRemindedAtTheirAlertAndABirthdayOnTheDayIsTimeSensitive() throws {
        let container = try LocalStore.container(inMemory: true)
        let birthday = PersonalEvent(title: "Hajurba", date: BikramSambatDate(year: 2083, month: 9, day: 6), repeats: .yearlyOnDate,
                                     alertDaysBefore: 0)
        let exam = PersonalEvent(title: "Exam", date: BikramSambatDate(year: 2083, month: 9, day: 9), alertDaysBefore: 2)
        let meeting = PersonalEvent(title: "Meeting", date: BikramSambatDate(year: 2083, month: 9, day: 11), alertDaysBefore: 0)
        let quiet = PersonalEvent(title: "No alert", date: BikramSambatDate(year: 2083, month: 9, day: 10))
        [birthday, exam, meeting, quiet].forEach(container.mainContext.insert)
        let plan = ReminderPlanner(remindsHolidays: false, remindsFestivals: false)
            .plan(events: [birthday, exam, meeting, quiet], now: try now(), timeZone: .nepal, settings: latin)
        #expect(plan.map(\.title) == ["Hajurba", "Exam", "Meeting"])
        #expect(plan.map(\.isTimeSensitive) == [true, false, false])
        #expect(plan.dropFirst().first?.body == "in 2 days · 9 Poush 2083")
        #expect(plan.allSatisfy { $0.category == .birthdays })
    }

    @Test func eachNewMonthIsRemindedTheEveningBefore() throws {
        let plan = ReminderPlanner(remindsFestivals: false, remindsBirthdays: false, clockZone: .nepal)
            .plan(events: [], now: try now(), timeZone: .nepal, settings: latin)
        let falgun = try #require(plan.first { $0.id == "month-2083-11" })
        let first = try #require(GregorianDate(BikramSambatDate(year: 2083, month: 11, day: 1)))
        let eve = try #require(first.advanced(byDays: -1).flatMap { CalendarTimeLayout.midnight($0, in: .nepal) })
        #expect(falgun.title == "\(BikramSambatDate.monthName(11, style: .transliterated)) begins tomorrow")
        #expect(falgun.category == .month)
        #expect(falgun.fireDate == eve.addingTimeInterval(18 * 3600))
        #expect(!ReminderPlanner(remindsHolidays: false, remindsFestivals: false, remindsBirthdays: false)
            .plan(events: [], now: try now(), timeZone: .nepal, settings: latin).contains { $0.id.hasPrefix("month-") })
    }

    @Test func remindersComeByTheMacsClockForANepalDay() throws {
        let london = try #require(TimeZone(identifier: "Europe/London"))
        let plan = ReminderPlanner(remindsFestivals: false, remindsBirthdays: false, clockZone: london)
            .plan(events: [], now: try now(), timeZone: .nepal, settings: latin)
        let christmas = try #require(plan.first { $0.id == "holiday-2083-9-10" })
        #expect(christmas.fireDate == (try TestDates.utc(2026, 12, 24, 18, 0)))
    }

    @Test func pastMomentsAndTheRangesEndAreLeftOut() throws {
        let late = try TestDates.utc(2026, 12, 24, 13, 0)
        let plan = ReminderPlanner(remindsFestivals: false, remindsBirthdays: false, clockZone: .nepal).plan(events: [], now: late, timeZone: .nepal, settings: latin)
        #expect(!plan.contains { $0.id == "holiday-2083-9-10" })
        #expect(ReminderPlanner().plan(events: [], now: try TestDates.utc(2100, 1, 1, 0, 0), timeZone: .nepal, settings: latin).isEmpty)
    }

    @Test func theModelAsksOnceThereIsSomethingAndRemembersTheSwitches() async throws {
        let scheduler = FakeReminderScheduler()
        let store = SettingsStore(defaults: try scratch.make())
        let settings = DisplaySettingsModel(store: store)
        let model = RemindersModel(scheduler: scheduler, settings: settings, store: store)
        await model.reschedule(now: try now())
        #expect(scheduler.asked == 0)
        #expect(scheduler.replaced.isEmpty)
        await model.reschedule(now: try now(), asking: true)
        #expect(scheduler.asked == 1)
        #expect(scheduler.replaced.last == model.scheduled)
        #expect(!model.scheduled.isEmpty)

        model.remindsHolidays = false
        model.remindsFestivals = false
        model.remindsBirthdays = false
        await model.reschedule(now: try now())
        #expect(model.scheduled.isEmpty)
        #expect(scheduler.asked == 1)
        #expect(!store.remindsHolidays && !store.remindsFestivals && !store.remindsBirthdays)
        #expect(!RemindersModel(scheduler: scheduler, settings: settings, store: store).remindsHolidays)
    }

    @Test func aSwitchTurnedOnElsewhereDoesNotAskHere() async throws {
        let scheduler = FakeReminderScheduler()
        let defaults = try scratch.make()
        let store = SettingsStore(defaults: defaults)
        store.remindsHolidays = false
        let model = RemindersModel(scheduler: scheduler, settings: DisplaySettingsModel(store: store), store: store)

        SettingsStore(defaults: defaults).remindsHolidays = true
        model.reload()
        await model.pending?.value

        #expect(model.remindsHolidays)
        #expect(scheduler.asked == 0)
    }

    @Test func refusedNotificationsScheduleNothing() async throws {
        let scheduler = FakeReminderScheduler()
        scheduler.allows = false
        let model = RemindersModel(scheduler: scheduler, settings: DisplaySettingsModel(store: SettingsStore(defaults: try scratch.make())))
        await model.reschedule(now: try now(), asking: true)
        #expect(scheduler.replaced.isEmpty)
        #expect(model.scheduled.isEmpty)
        await model.reschedule(now: try now(), asking: true)
        #expect(scheduler.asked == 1)
    }

    @Test func followingAFestivalReschedules() async throws {
        let scheduler = FakeReminderScheduler()
        scheduler.answered = true
        let store = SettingsStore(defaults: try scratch.make())
        let festivals = FestivalsModel(now: try now(), store: store)
        let model = RemindersModel(
            scheduler: scheduler, settings: DisplaySettingsModel(store: store), store: store, festivals: festivals
        )
        let watcher = Task { await model.keepScheduled(refreshEvery: .seconds(3600), settle: .milliseconds(500)) }
        defer { watcher.cancel() }
        for _ in 0 ..< 300 where scheduler.replaced.isEmpty { try await Task.sleep(for: .milliseconds(10)) }
        let before = scheduler.replaced.count
        let upcoming = festivals.upcoming.prefix(3).map(\.self)
        let maghe = try #require(festivals.upcoming.first { $0.festival.english == "Maghe Sankranti" })

        festivals.setFollowed(true, maghe)
        for festival in upcoming {
            try await Task.sleep(for: .milliseconds(10))
            festivals.setFollowed(true, festival)
        }
        for _ in 0 ..< 300 where scheduler.replaced.count == before { try await Task.sleep(for: .milliseconds(10)) }
        try await Task.sleep(for: .milliseconds(800))

        #expect(scheduler.replaced.count == before + 1)
        #expect(model.planner.followedFestivals.contains("Maghe Sankranti"))
    }

    @Test func pagingTheCalendarDoesNotReplanReminders() async throws {
        let scheduler = FakeReminderScheduler()
        scheduler.answered = true
        let store = SettingsStore(defaults: try scratch.make())
        let center = NotificationCenter()
        let appleCalendar = AppleCalendarModel(source: FakeCalendarSource(), notifications: center)
        let calendarWatcher = Task { await appleCalendar.watchChanges() }
        defer { calendarWatcher.cancel() }
        let model = RemindersModel(
            scheduler: scheduler, settings: DisplaySettingsModel(store: store), store: store, appleCalendar: appleCalendar
        )
        let watcher = Task { await model.keepScheduled(refreshEvery: .seconds(3600), settle: .milliseconds(10)) }
        defer { watcher.cancel() }
        for _ in 0 ..< 100 where scheduler.replaced.isEmpty { try await Task.sleep(for: .milliseconds(10)) }
        let before = scheduler.replaced.count

        for month in 1 ... 12 {
            appleCalendar.load(
                from: GregorianDate(year: 2027, month: month, day: 1), through: GregorianDate(year: 2027, month: month, day: 28),
                timeZone: .nepal
            )
            try await Task.sleep(for: .milliseconds(20))
        }
        #expect(scheduler.replaced.count == before)

        center.post(name: FakeCalendarSource.changed, object: nil)
        for _ in 0 ..< 100 where scheduler.replaced.count == before { try await Task.sleep(for: .milliseconds(10)) }
        #expect(scheduler.replaced.count > before)
    }

    @Test func linksRoundTrip() throws {
        let date = BikramSambatDate(year: 2083, month: 9, day: 6)
        #expect(AppLink.calendar(date).url.absoluteString == "nepalkit://calendar/2083-9-6")
        #expect(AppLink(AppLink.calendar(date).url) == .calendar(date))
        #expect(AppLink(try #require(URL(string: "https://calendar/2083-9-6"))) == nil)
        #expect(AppLink(try #require(URL(string: "nepalkit://calendar/2083-9"))) == nil)
        #expect(ReminderCategory.allCases.map(\.identifier) == ["nepalkit.month", "nepalkit.festivals", "nepalkit.birthdays", "nepalkit.family", "nepalkit.brief"])
        let model = CalendarWindowModel(grid: try MonthGridModel.kartik2083())
        model.viewMode = .year
        model.open(date)
        #expect(model.viewMode == .month && model.selected?.bikramSambat == date)
    }
}
