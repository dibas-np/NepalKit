// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import CoreData
import Foundation
import NepalKitCore
import NepalKitStore
import Testing
@testable import NepalKitWatchSupport

@MainActor
struct WatchEventsTests {
    private let today = GregorianDate(year: 2026, month: 12, day: 16)
    private let latin = DisplaySettings(digits: .latin, monthNames: .transliterated)
    private let birthday = WatchEvent(
        key: "1", title: "Aama", date: BikramSambatDate(year: 2050, month: 9, day: 14), repeats: .yearlyOnDate, alertDaysBefore: 2
    )
    private let anniversary = WatchEvent(
        key: "2", title: "Anniversary", date: BikramSambatDate(year: 2070, month: 9, day: 3), repeats: .yearlyOnDate, alertDaysBefore: 0
    )

    private func utc(_ hour: Int, day: Int = 16) throws -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
        return try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour)))
    }

    private func calendar(_ identifier: String) throws -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: identifier))
        return calendar
    }

    @Test func onlyEventsMarkedForTheWatchShow() throws {
        let container = try LocalStore.container(inMemory: true)
        container.mainContext.insert(PersonalEvent(title: "Aama", date: BikramSambatDate(year: 2050, month: 9, day: 14), repeats: .yearlyOnDate))
        container.mainContext.insert(PersonalEvent(
            title: "Private", date: BikramSambatDate(year: 2050, month: 9, day: 15), repeats: .yearlyOnDate, showsOnWatch: false
        ))
        #expect(WatchEvent.stored(in: container).map(\.title) == ["Aama"])
        #expect(WatchEvent.stored(in: nil).isEmpty)
    }

    @Test func eventsComeSoonestFirstWithTheirDetail() throws {
        let past = WatchEvent(key: "3", title: "Wedding", date: BikramSambatDate(year: 2080, month: 1, day: 1))
        let rows = WatchEventRow.upcoming([birthday, past, anniversary], from: today, settings: latin)
        #expect(rows.map(\.title) == ["Anniversary", "Aama"])
        let aama = try #require(rows.last)
        #expect(aama.daysAway == 13)
        #expect(aama.daysText == "13 d")
        #expect(aama.caption == "IN 13 DAYS")
        #expect(aama.dateText == "14 Poush")
        #expect(aama.gregorianText == "Tue, 29 December 2026")
        #expect(aama.repeatText == "Every year on 14 Poush")
        #expect(aama.alertText == "Alert 2 days before, 9 AM")
        #expect(aama.lunarText == nil)
        #expect(aama.spoken == "Aama, in 13 days, 14 Poush")
        #expect(rows.first?.daysText == "2 d")
        let onTheDay = WatchEvent(key: "6", title: "Puja", date: BikramSambatDate(year: 2083, month: 9, day: 1))
        let todayRow = try #require(WatchEventRow.upcoming([onTheDay], from: today, settings: latin).first)
        #expect((todayRow.daysAway, todayRow.daysText, todayRow.caption, todayRow.repeatText) == (0, "today", "TODAY", "Once"))
        #expect(WatchEventRow.upcoming([birthday], from: today, settings: .watch).first?.dateText == "१४ पुस")
        #expect(WatchEventRow.upcoming([], from: today, settings: latin).isEmpty)
    }

    @Test func aTithiBirthdayNamesItsLunarDay() throws {
        let lunar = try #require(Tithi(number: 13).flatMap { LunarDay(month: 9, tithi: $0) })
        let event = WatchEvent(
            key: "4", title: "Aama", date: BikramSambatDate(year: 2050, month: 9, day: 1), repeats: .yearlyOnTithi, lunarDay: lunar
        )
        let row = try #require(WatchEventRow.upcoming([event], from: today, settings: latin).first)
        #expect(row.lunarText == "Poush Shukla Trayodashi")
        #expect(row.repeatText == "Every year on the same tithi")
        #expect((0 ..< 400).contains(row.daysAway))
        let date = try #require(BikramSambatDate(row.gregorian))
        #expect(LunarDay(date) == lunar)
    }

    @Test func eventAlertsComeAtNineWhereTheWearerIs() throws {
        let plan = try WatchReminder.plan(
            now: utc(6), localTimeZone: #require(TimeZone(identifier: "Australia/Sydney")), settings: latin,
            remindsMonthsAndHolidays: false, events: [birthday, anniversary]
        )
        #expect(plan.map(\.title) == ["Anniversary", "Aama"])
        #expect(plan.allSatisfy { $0.category == .birthdays && $0.id.hasPrefix("watch-event-") })
        let sydney = try calendar("Australia/Sydney")
        #expect(sydney.dateComponents([.month, .day, .hour], from: plan[0].fireDate) == DateComponents(month: 12, day: 18, hour: 9))
        #expect(sydney.dateComponents([.month, .day, .hour], from: plan[1].fireDate) == DateComponents(month: 12, day: 27, hour: 9))
        #expect(plan[0].body == "Today · 3 Poush 2083")
        #expect(plan[1].body == "In 2 days · 14 Poush 2083")
    }

    @Test func anEventWithATimeSaysItAndAlertsBeforeItStarts() throws {
        let call = WatchEvent(
            key: "7", title: "Call", date: BikramSambatDate(year: 2083, month: 9, day: 5),
            time: EventTime(startMinute: 19 * 60, durationMinutes: 60, timeZone: .nepal), alertMinutesBefore: 10
        )
        let row = try #require(WatchEventRow.upcoming([call], from: today, settings: latin).first)
        #expect(row.timeText == "19:00" && row.alertText == "Alert 10 minutes before" && row.spoken.hasSuffix("5 Poush, 19:00"))
        let plan = try WatchReminder.plan(
            now: utc(6), localTimeZone: #require(TimeZone(identifier: "Australia/Sydney")), settings: latin,
            remindsMonthsAndHolidays: false, events: [call]
        )
        #expect(plan.count == 1 && plan.first?.body == "19:00 · 5 Poush 2083")
        #expect(plan.first?.fireDate == (try utc(13, day: 20)).addingTimeInterval(5 * 60))

        let losAngeles = try #require(TimeZone(identifier: "America/Los_Angeles"))
        let poush1 = BikramSambatDate(year: 2083, month: 9, day: 1)
        let away = WatchEvent(key: "8", title: "Away", date: poush1, time: EventTime(startMinute: 20 * 60, durationMinutes: 60, timeZone: losAngeles))
        let awayRow = try #require(WatchEventRow.upcoming([away], from: today.advanced(byDays: 1) ?? today, settings: latin).first)
        let early = WatchEvent(key: "9", title: "Zoom", date: call.date, time: EventTime(startMinute: 60, durationMinutes: 60, timeZone: .nepal))
        let allDay = WatchEvent(key: "10", title: "Puja", date: call.date)
        #expect(WatchEventRow.upcoming([call, early, allDay], from: today, settings: latin).map(\.title) == ["Puja", "Zoom", call.title])
        #expect(awayRow.timeText == "09:45" && awayRow.dateText == "2 Poush" && awayRow.daysAway == 0 && awayRow.alertText == nil)
    }

    @Test func eachSwitchGatesOnlyItsOwnReminders() throws {
        let now = try utc(6)
        let both = WatchReminder.plan(now: now, localTimeZone: .gmt, settings: latin, events: [birthday])
        #expect(both.contains { $0.category == .birthdays })
        #expect(both.contains { $0.category == .month })
        let eventsOnly = WatchReminder.plan(now: now, localTimeZone: .gmt, settings: latin, remindsMonthsAndHolidays: false, events: [birthday])
        #expect(eventsOnly.map(\.category) == [.birthdays])
        let noEvents = WatchReminder.plan(now: now, localTimeZone: .gmt, settings: latin, events: [])
        #expect(!noEvents.contains { $0.category == .birthdays })
        let silent = WatchEvent(key: "5", title: "Silent", date: birthday.date, repeats: .yearlyOnDate)
        #expect(WatchReminder.plan(now: now, localTimeZone: .gmt, settings: latin, remindsMonthsAndHolidays: false, events: [silent]).isEmpty)
    }

    @Test func manyEventsStayWithinTheLimit() throws {
        let events = (1 ... 60).map {
            WatchEvent(key: "\($0)", title: "Event \($0)", date: BikramSambatDate(year: 2050, month: 9, day: $0 % 28 + 2), repeats: .yearlyOnDate,
                       alertDaysBefore: 0)
        }
        let plan = WatchReminder.plan(now: try utc(6), localTimeZone: .gmt, settings: latin, events: events)
        #expect(plan.count == WatchReminder.limit)
        #expect(Set(plan.map(\.id)).count == plan.count)
        #expect(plan.map(\.fireDate) == plan.map(\.fireDate).sorted())
    }

    @Test func anEventDayRaisesTheGlance() throws {
        let days = WatchEventRow.days(of: [birthday, anniversary], from: today)
        #expect(days == [GregorianDate(year: 2026, month: 12, day: 18)])
        let defaults = try #require(UserDefaults(suiteName: "watch-event-days-\(UUID().uuidString)"))
        #expect(WatchSettings.eventDays(in: defaults).isEmpty)
        #expect(WatchSettings.setEventDays(days, in: defaults))
        #expect(!WatchSettings.setEventDays(days, in: defaults), "unchanged, so the complications aren't reloaded")
        #expect(WatchSettings.eventDays(in: defaults) == days)

        let glance = try #require(WatchGlance.at(try utc(6, day: 18), settings: latin, eventDays: days))
        #expect(glance.relevance == WatchGlance.highRelevance)
        #expect(WatchGlance.at(try utc(6, day: 18), settings: latin)?.relevance == WatchGlance.lowRelevance)
    }

    @Test func theEventSwitchIsTheWatchsOwnAndStartsOn() throws {
        let defaults = try #require(UserDefaults(suiteName: "watch-event-switch-\(UUID().uuidString)"))
        #expect(WatchSettings.remindsEvents(in: defaults))
        defaults.set(false, forKey: SharedSettings.remindsBirthdaysKey)
        #expect(WatchSettings.remindsEvents(in: defaults))
        defaults.set(false, forKey: WatchSettings.eventRemindersKey)
        #expect(!WatchSettings.remindsEvents(in: defaults))
        #expect(!SettingsMirror.keys.contains(WatchSettings.eventRemindersKey))
    }

    @Test(.timeLimit(.minutes(1)))
    func aChangeFromICloudFetchesAgain() async throws {
        let container = try LocalStore.container(inMemory: true)
        let data = WatchSyncedData(container: container)
        #expect(data.events.isEmpty && data.people.isEmpty)
        let (changes, signal) = AsyncStream.makeStream(of: Void.self)
        data.observe { signal.yield() }
        container.mainContext.insert(PersonalEvent(title: "Aama", date: birthday.date, repeats: .yearlyOnDate))
        container.mainContext.insert(FamilyMember(name: "Maya", city: "Sydney", timeZone: try #require(TimeZone(identifier: "Australia/Sydney"))))
        try container.mainContext.save()
        NotificationCenter.default.post(name: .NSPersistentStoreRemoteChange, object: nil)
        var iterator = changes.makeAsyncIterator()
        await iterator.next()
        #expect(data.events.map(\.title) == ["Aama"])
        #expect(data.people.map(\.city) == ["Sydney"])
        #expect(!data.reload(), "nothing new to show")
    }
}
