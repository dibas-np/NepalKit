// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore
import Testing
@testable import NepalKitWatchSupport

@MainActor
struct WatchPagesTests {
    private let today = GregorianDate(year: 2026, month: 12, day: 16)
    private let poush1 = BikramSambatDate(year: 2083, month: 9, day: 1)
    private let latin = DisplaySettings(digits: .latin, monthNames: .transliterated)

    private func utc(_ hour: Int, day: Int = 16) throws -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
        return try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour)))
    }

    private func zone(_ identifier: String) throws -> TimeZone {
        try #require(TimeZone(identifier: identifier))
    }

    @Test func aMonthSitsInItsWeekdayColumns() throws {
        let month = try #require(WatchMonth(year: 2083, month: 9, today: poush1, settings: .watch))
        #expect(month.title == "पुस २०८३")
        #expect(month.spokenTitle == "Poush 2083")
        #expect(month.weekdays == ["आ", "सो", "मं", "बु", "बि", "शु", "श"])
        #expect(month.cells.prefix(3).allSatisfy { $0 == nil })
        let days = month.cells.compactMap(\.self)
        #expect(days.count == 30)
        #expect(days.filter(\.isWeeklyHoliday).map(\.day) == [4, 5, 11, 12, 18, 19, 25, 26])
        #expect((0 ..< 7).filter(month.isWeeklyHolidayColumn) == [0, 6])
        #expect(days.filter(\.isToday).map(\.day) == [1])
        #expect(days[9].isHoliday, "Christmas, 10 Poush")
        #expect(days[23].hasFestival && !days[23].isHoliday, "Tol Lhosar, 24 Poush")
        #expect(days[0].text == "१")
        #expect(days[3].spoken == "4 Poush, Saturday")
        #expect(days[0].spoken.hasSuffix("today"))
        #expect(WatchMonth(year: 1900, month: 1, today: nil, settings: .watch) == nil)
    }

    @Test func monthsRunAroundTodayAndStopAtTheData() {
        let months = WatchMonth.months(around: poush1, before: 2, after: 3, settings: latin)
        #expect(months.map(\.month) == [7, 8, 9, 10, 11, 12])
        #expect(Set(months.map(\.id)).count == months.count)
        let last = WatchMonth.months(around: BikramSambatDate(year: 2084, month: 12, day: 1), before: 0, after: 5, settings: latin)
        #expect(last.count == 1)
    }

    @Test func convertingSaysTheOtherDateAndHowFarAway() throws {
        var conversion = WatchConversion(today: today)
        #expect(conversion.direction == .toGregorian)
        #expect((conversion.year, conversion.month, conversion.day) == (2083, 9, 1))
        conversion.setMonth(10)
        let answer = try #require(conversion.answer(today: today, settings: latin))
        #expect(answer.text == "Fri, 15 January 2027")
        #expect(answer.relative == "in 30 days")
        #expect(answer.spoken == "Fri, 15 January 2027, in 30 days")
        #expect(conversion.answer(today: today, settings: .watch)?.text == "शुक्र, १५ January २०२७")

        conversion.swap()
        #expect(conversion.direction == .toBikramSambat)
        #expect((conversion.year, conversion.month, conversion.day) == (2027, 1, 15))
        #expect(conversion.answer(today: today, settings: latin)?.text == "Fri, 1 Magh 2083")
        #expect(conversion.monthName(2, settings: latin) == "Feb")
        conversion.swap()
        #expect(conversion.monthName(2, settings: latin) == "Jestha")
    }

    @Test func theDayStaysInsideThePickedMonth() {
        var conversion = WatchConversion(today: today)
        conversion.setDay(32)
        #expect(conversion.day == conversion.dayCount())
        conversion.swap()
        conversion.setMonth(2)
        conversion.setDay(31)
        #expect(conversion.day == 28)
        #expect(conversion.years().contains(2026))
        #expect(WatchConversion(today: today).years() == CalendarDataset.bundled.supportedRange)
    }

    @Test func datesOutsideTheDataHaveNoAnswer() {
        var conversion = WatchConversion(today: GregorianDate(year: 1900, month: 1, day: 1))
        #expect(conversion.direction == .toBikramSambat)
        #expect(conversion.answer(today: today, settings: latin) == nil)
        conversion.swap()
        #expect(conversion.direction == .toBikramSambat, "nothing to swap to")
    }

    @Test func relativeDaysReadNaturally() {
        #expect(WatchDayCopy.relative(0, digits: .latin) == "today")
        #expect(WatchDayCopy.relative(1, digits: .latin) == "tomorrow")
        #expect(WatchDayCopy.relative(-1, digits: .latin) == "yesterday")
        #expect(WatchDayCopy.relative(-3, digits: .latin) == "3 days ago")
        #expect(WatchDayCopy.relative(31, digits: .devanagari) == "in ३१ days")
        #expect(WatchDayCopy.daysTo("Dashain", days: 1) == "day to Dashain")
    }

    @Test func festivalsAheadCountDown() throws {
        let rows = WatchFestivalRow.upcoming(after: today, count: 5, settings: .watch)
        #expect(rows.count == 5)
        let first = try #require(rows.first)
        #expect(first.daysAway == 8)
        #expect(first.dateText == "९ पुस")
        #expect(first.daysText == "८ d")
        #expect(first.isPublicHoliday)
        #expect(first.spoken.hasPrefix("Udhauli, in 8 days, 9 Poush"))
        #expect(rows.map(\.daysAway) == rows.map(\.daysAway).sorted())
        #expect(Set(rows.map(\.id)).count == rows.count)
    }

    @Test func familyClocksStartWithKathmandu() throws {
        let sydney = WatchPerson(name: "Maya", city: "Sydney", timeZone: try zone("Australia/Sydney"))
        let morning = try WatchFamilyRow.rows(for: [sydney], now: utc(6), settings: latin)
        #expect(morning.map(\.city) == ["Kathmandu", "Sydney"])
        #expect(morning.map(\.time) == ["11:45", "17:00"])
        #expect(morning.allSatisfy { $0.isAwake })
        #expect(morning[1].dayNote == nil)

        let evening = try WatchFamilyRow.rows(for: [sydney], now: utc(14), settings: .watch)
        #expect(evening[1].time == "०१:००")
        #expect(evening[1].dayNote == "Tomorrow")
        #expect(!evening[1].isAwake)
        #expect(evening[1].spoken == "Sydney, 01:00, tomorrow")
        let nameOnly = WatchPerson(name: "Dad", city: "", timeZone: try zone("Europe/London"))
        let londonMorning = try WatchFamilyRow.rows(for: [nameOnly], now: utc(6), settings: latin)
        #expect(londonMorning[1].city == "Dad")
        let earlyInNepal = try WatchFamilyRow.rows(for: [nameOnly], now: utc(20, day: 15), settings: latin)
        #expect(earlyInNepal[1].dayNote == "Yesterday")
    }

    @Test func theCallWindowIsWhenEveryoneIsAwake() throws {
        let people = try ["Australia/Sydney", "Asia/Qatar", "Europe/London"].map {
            WatchPerson(name: $0, city: $0, timeZone: try zone($0))
        }
        let now = try utc(6)
        #expect(WatchFamilyRow.callWindow(for: people, now: now, settings: latin) == "Call window 13:45 to 16:45")
        #expect(WatchFamilyRow.callWindow(for: [], now: now, settings: latin) == nil)
        let apart = try ["Europe/London", "Asia/Singapore", "America/Los_Angeles"].map {
            WatchPerson(name: $0, city: $0, timeZone: try zone($0))
        }
        #expect(WatchFamilyRow.callWindow(for: apart, now: now, settings: latin) == WatchDayCopy.noCallWindow)
    }

    @Test func theStoredFamilyComesInOrder() throws {
        let container = try LocalStore.container(inMemory: true)
        container.mainContext.insert(FamilyMember(name: "Dad", city: "London", timeZone: try zone("Europe/London"), order: 1))
        container.mainContext.insert(FamilyMember(name: "Maya", city: "Sydney", timeZone: try zone("Australia/Sydney"), order: 0))
        #expect(WatchPerson.stored(in: container).map(\.city) == ["Sydney", "London"])
        #expect(WatchPerson.stored(in: nil).isEmpty)
    }

    @Test func theWelcomeShowsOnce() throws {
        let defaults = try #require(UserDefaults(suiteName: "watch-welcome-\(UUID().uuidString)"))
        #expect(WatchWelcome.isNeeded(in: defaults))
        WatchWelcome.markSeen(in: defaults)
        #expect(!WatchWelcome.isNeeded(in: defaults))
    }

    @Test func remindersComeTheEveningBeforeAMonthOrAHoliday() throws {
        let sydney = try zone("Australia/Sydney")
        let reminders = try WatchReminder.plan(now: utc(6), localTimeZone: sydney, settings: latin)
        #expect(!reminders.isEmpty && reminders.count <= WatchReminder.limit)
        #expect(reminders.map(\.fireDate) == reminders.map(\.fireDate).sorted())
        #expect(reminders.allSatisfy { $0.id.hasPrefix(WatchReminder.idPrefix) })
        #expect(Set(reminders.map(\.id)).count == reminders.count)

        let magh = try #require(reminders.first { $0.id == "watch-month-2083-10" })
        #expect(magh.title == "Magh starts tomorrow")
        #expect(magh.body == "1 Magh 2083 · 15 January 2027")
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = sydney
        #expect(calendar.dateComponents([.month, .day, .hour], from: magh.fireDate) == DateComponents(month: 1, day: 14, hour: 18))

        let holiday = try #require(reminders.first { $0.title == WatchDayCopy.holidayTomorrow })
        #expect(holiday.body.contains("Udhauli"))
        #expect(WatchReminder.Category.festivals.identifier == "nepalkit.festivals")
    }

    @Test func theGlanceRingsTheMonthAndCountsToTheNextFestival() throws {
        let glance = try #require(WatchGlance.at(try utc(6), settings: latin))
        #expect((glance.day, glance.monthLength) == (1, 30))
        #expect(glance.monthProgress == 1.0 / 30)
        #expect(glance.dateText == "1 Poush 2083")
        #expect(glance.nextFestival == "Udhauli in 8 days")
        #expect(glance.spoken == "1 Poush 2083, Udhauli in 8 days")
        #expect(glance.relevance == WatchGlance.lowRelevance)
        #expect(try WatchGlance.at(try utc(6), settings: .watch)?.dayText == "१")

        let eve = try #require(WatchGlance.at(try utc(6, day: 15), settings: latin))
        #expect(eve.day == eve.monthLength)
        #expect(eve.relevance == WatchGlance.highRelevance)
        #expect(WatchGlance.at(.distantPast, settings: latin) == nil)
    }

    @Test func glancesChangeAtNepalMidnight() throws {
        let dates = WatchGlance.entryDates(from: try utc(6), days: 3)
        #expect(dates.count == 4)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .nepal
        #expect(dates.dropFirst().allSatisfy { calendar.component(.hour, from: $0) == 0 && calendar.component(.minute, from: $0) == 0 })
    }

    @Test func nepalTimeTicksEachMinute() throws {
        let now = try utc(6).addingTimeInterval(30)
        let dates = WatchNepalTime.minuteDates(from: now, count: 3)
        #expect(dates == [now, try utc(6).addingTimeInterval(60), try utc(6).addingTimeInterval(120)])
        #expect(WatchNepalTime.text(at: now, settings: .watch) == "११:४५")
        #expect(WatchNepalTime.spoken(at: now) == "11:45 in Nepal")
        #expect(WatchNepalTime.minuteDates(from: now, count: 0) == [now])
        #expect(WatchNepalTime.dateAndTime(at: now, settings: .watch) == "१ पुस · ११:४५")
        #expect(WatchNepalTime.spokenDateAndTime(at: now) == "1 Poush, 11:45 in Nepal")
        #expect(WatchNepalTime.dateAndTime(at: .distantPast, settings: .watch) == WatchNepalTime.text(at: .distantPast, settings: .watch))
    }

    @Test func settingsDefaultToNepaliAndUseTheMacsKeys() throws {
        let defaults = try #require(UserDefaults(suiteName: "watch-settings-\(UUID().uuidString)"))
        #expect(WatchSettings.display(in: defaults) == .watch)
        #expect(WatchSettings.remindsMonthsAndHolidays(in: defaults))
        defaults.set("latin", forKey: SharedSettings.digitScriptKey)
        defaults.set("transliterated", forKey: SharedSettings.monthNameStyleKey)
        defaults.set(false, forKey: WatchSettings.remindersKey)
        #expect(WatchSettings.display(in: defaults) == latin)
        #expect(!WatchSettings.remindsMonthsAndHolidays(in: defaults))
    }

    @Test func theReminderSwitchIsTheWatchsOwnAndKeepsItsOldValue() throws {
        let defaults = try #require(UserDefaults(suiteName: "watch-switch-\(UUID().uuidString)"))
        defaults.set(false, forKey: SharedSettings.remindsHolidaysKey)
        WatchSettings.adoptReminderSwitch(in: defaults)
        #expect(!WatchSettings.remindsMonthsAndHolidays(in: defaults))

        defaults.set(true, forKey: SharedSettings.remindsHolidaysKey)
        WatchSettings.adoptReminderSwitch(in: defaults)
        #expect(!WatchSettings.remindsMonthsAndHolidays(in: defaults))
    }

    @Test func settingsMoveToTheAppGroupOnce() throws {
        let old = try #require(UserDefaults(suiteName: "watch-old-\(UUID().uuidString)"))
        let group = try #require(UserDefaults(suiteName: "watch-group-\(UUID().uuidString)"))
        old.set("latin", forKey: SharedSettings.digitScriptKey)
        old.set("transliterated", forKey: SharedSettings.monthNameStyleKey)
        old.set([SharedSettings.digitScriptKey: "latin"], forKey: SettingsMirror.lastSyncedKey)
        group.set("nepali", forKey: SharedSettings.monthNameStyleKey)
        WatchSettings.moveSettings(from: old, to: group)
        #expect(WatchSettings.display(in: group) == DisplaySettings(digits: .latin, monthNames: .nepali))
        #expect(group.dictionary(forKey: SettingsMirror.lastSyncedKey)?[SharedSettings.digitScriptKey] as? String == "latin")
        old.set("devanagari", forKey: SharedSettings.digitScriptKey)
        group.removeObject(forKey: SharedSettings.digitScriptKey)
        WatchSettings.moveSettings(from: old, to: group)
        #expect(group.object(forKey: SharedSettings.digitScriptKey) == nil)
    }

    @Test func aFollowedFestivalIsRemindedTwoMorningsBefore() throws {
        let sydney = try zone("Australia/Sydney")
        let row = try #require(WatchFestivalRow.upcoming(after: today, count: 1, settings: latin).first)
        #expect(row.gregorianText == "Thu, 24 December 2026")
        let reminder = try #require(WatchReminder.festival(row, now: try utc(6), localTimeZone: sydney))
        #expect(reminder.id.hasPrefix(WatchReminder.followedPrefix))
        #expect(reminder.category == .festivals)
        #expect(reminder.body == "9 Poush · Thu, 24 December 2026")
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = sydney
        #expect(calendar.dateComponents([.month, .day, .hour], from: reminder.fireDate) == DateComponents(month: 12, day: 22, hour: 9))
        let late = try #require(WatchReminder.festival(row, now: try utc(0, day: 22), localTimeZone: sydney))
        #expect(calendar.component(.day, from: late.fireDate) == 23)
        #expect(WatchReminder.festival(row, now: try utc(0, day: 24), localTimeZone: sydney) == nil)
    }
}
