// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore
import Testing
@testable import NepalKit

@MainActor
struct CalendarCopiesTests {
    private let latin = DisplaySettings(digits: .latin, monthNames: .transliterated)
    private let today = GregorianDate(year: 2026, month: 12, day: 18)
    private let scratch = ScratchDefaults()

    private func event(_ title: String, _ date: BikramSambatDate, repeats: EventRepeat = .yearlyOnDate, marked: Bool = true) -> PersonalEvent {
        let lunarDay = repeats.followsTheMoon ? LunarDay(date, in: AppData.dataset) : nil
        let event = PersonalEvent(title: title, date: date, repeats: repeats, lunarDay: lunarDay, showsInAppleCalendar: marked)
        event.createdAt = Date(timeIntervalSinceReferenceDate: Double(title.count) * 1000 + Double(date.day))
        return event
    }

    @Test func markedEventsWantTheirDatesForTwoYears() throws {
        let birthday = event("Hajurba", BikramSambatDate(year: 2070, month: 10, day: 1))
        let monthly = event("Puja", BikramSambatDate(year: 2083, month: 1, day: 5), repeats: .monthlyOnTithi)
        let hidden = event("Secret", BikramSambatDate(year: 2083, month: 10, day: 2), marked: false)
        let wanted = CalendarCopies.wanted([birthday, monthly, hidden], today: today, settings: latin, dataset: AppData.dataset)

        let birthdays = wanted.filter { $0.title == "Hajurba" }
        #expect(birthdays.map(\.date) == [GregorianDate(year: 2027, month: 1, day: 15), GregorianDate(year: 2028, month: 1, day: 15)])
        #expect(birthdays.first?.notes.hasPrefix("1 Magh 2083") == true)
        let pujas = wanted.filter { $0.title == "Puja" }.map(\.date)
        #expect((14 ... 17).contains(pujas.count))
        #expect(pujas.allSatisfy { $0 <= GregorianDate(year: 2028, month: 4, day: 12) })
        #expect(!wanted.contains { $0.title == "Secret" })
        let key = try #require(birthdays.first?.key)
        #expect(CalendarCopies.key(from: CalendarCopies.url(for: key)) == key)
        #expect(CalendarCopies.key(from: URL(string: "https://example.com")) == nil)
    }

    @Test func copiesCarryThePlaceAndTheNotes() throws {
        let puja = event("Puja", BikramSambatDate(year: 2083, month: 10, day: 1), repeats: .never)
        let before = CalendarCopies.wanted([puja], today: today, settings: latin, dataset: AppData.dataset)
        #expect(before.first?.location == "" && before.first?.notes == Strings.copyNotes("1 Magh 2083"))
        puja.location = "Patan"
        puja.notes = "Bring marigolds"
        let after = CalendarCopies.wanted([puja], today: today, settings: latin, dataset: AppData.dataset)
        #expect(after.first?.location == "Patan")
        #expect(after.first?.notes == "Bring marigolds\n\n" + Strings.copyNotes("1 Magh 2083"))
        let changes = CalendarCopies.changes(wanted: after, saved: before.map { SavedCopy(id: "old", copy: $0) }, today: today, marked: [puja])
        #expect(changes.remove == ["old"] && changes.add == after)
    }

    @Test func changesKeepHistoryAndDropWhatIsGone() {
        let birthday = event("Hajurba", BikramSambatDate(year: 2070, month: 10, day: 1))
        let gone = event("Gone", BikramSambatDate(year: 2070, month: 9, day: 1), marked: false)
        let wanted = CalendarCopies.wanted([birthday], today: today, settings: latin, dataset: AppData.dataset)
        let past = CalendarCopy(key: CalendarCopies.key(for: birthday, on: BikramSambatDate(year: 2082, month: 10, day: 1)),
                                title: "Hajurba", date: GregorianDate(year: 2026, month: 1, day: 15), notes: "")
        let pastGone = CalendarCopy(key: CalendarCopies.key(for: gone, on: BikramSambatDate(year: 2082, month: 9, day: 1)),
                                    title: "Gone", date: GregorianDate(year: 2025, month: 12, day: 16), notes: "")
        let renamed = CalendarCopy(key: wanted[0].key, title: "Old name", date: wanted[0].date, notes: wanted[0].notes)
        let saved = [
            SavedCopy(id: "past", copy: past), SavedCopy(id: "past gone", copy: pastGone),
            SavedCopy(id: "renamed", copy: renamed), SavedCopy(id: "kept", copy: wanted[1]), SavedCopy(id: "twice", copy: wanted[1]),
        ]
        let changes = CalendarCopies.changes(wanted: wanted, saved: saved, today: today, marked: [birthday, gone])
        #expect(Set(changes.remove) == ["past gone", "renamed", "twice"])
        #expect(changes.add == [wanted[0]])
    }

    @Test func aTimedEventOnAMacWestOfNepalIsReplacedNotDuplicated() throws {
        let losAngeles = try #require(TimeZone(identifier: "America/Los_Angeles"))
        let morning = event("Call", BikramSambatDate(year: 2083, month: 9, day: 3), repeats: .never)
        morning.time = EventTime(startMinute: 6 * 60, durationMinutes: 60, timeZone: .nepal)
        let wanted = { CalendarCopies.wanted([morning], today: today, settings: latin, dataset: AppData.dataset, macZone: losAngeles) }
        let before = wanted()
        #expect(before.map(\.date) == [GregorianDate(year: 2026, month: 12, day: 17)], "still yesterday on this Mac")
        let saved = before.map { SavedCopy(id: "old", copy: $0) }
        let unchanged = CalendarCopies.changes(wanted: before, saved: saved, today: today, marked: [morning])
        #expect(unchanged.add.isEmpty && unchanged.remove.isEmpty)
        morning.title = "Family call"
        let changes = CalendarCopies.changes(wanted: wanted(), saved: saved, today: today, marked: [morning])
        #expect(changes.remove == ["old"] && changes.add.map(\.title) == ["Family call"])
    }

    @Test func anEventStillOnYesterdayInItsOwnZoneIsCopiedAndKept() throws {
        let losAngeles = try #require(TimeZone(identifier: "America/Los_Angeles"))
        let evening = event("Dinner", BikramSambatDate(year: 2083, month: 9, day: 2), repeats: .never)
        evening.time = EventTime(startMinute: 20 * 60, durationMinutes: 60, timeZone: losAngeles)
        let wanted = CalendarCopies.wanted([evening], today: today, settings: latin, dataset: AppData.dataset, macZone: .nepal)
        #expect(wanted.map(\.date) == [today])
        let changes = CalendarCopies.changes(wanted: wanted, saved: wanted.map { SavedCopy(id: "a", copy: $0) }, today: today, marked: [evening])
        #expect(changes.add.isEmpty && changes.remove.isEmpty)
    }

    @Test func copiesStayWhenTodayIsPastTheLastSupportedYear() {
        let exam = event("Exam", BikramSambatDate(year: 2084, month: 12, day: 20), repeats: .never)
        let copy = CalendarCopy(key: CalendarCopies.key(for: exam, on: exam.date), title: "Exam", date: GregorianDate(year: 2028, month: 4, day: 2), notes: "")
        let changes = CalendarCopies.changes(
            wanted: [], saved: [SavedCopy(id: "a", copy: copy)], today: GregorianDate(year: 2028, month: 5, day: 1), marked: [exam]
        )
        #expect(changes.add.isEmpty && changes.remove.isEmpty)
    }

    @Test func switchingAllDayOnYesterdaysEventLeavesOneCopy() {
        let puja = event("Puja", BikramSambatDate(year: 2083, month: 9, day: 2), repeats: .never)
        let time = EventTime(startMinute: 8 * 60, durationMinutes: 60, timeZone: .nepal)
        let yesterday = today.advanced(byDays: -1) ?? today
        func changes(from old: EventTime?, to new: EventTime?) -> (add: [CalendarCopy], remove: [String]) {
            puja.time = old
            let saved = CalendarCopies.wanted([puja], today: yesterday, settings: latin, dataset: AppData.dataset, macZone: .nepal)
            puja.time = new
            let wanted = CalendarCopies.wanted([puja], today: today, settings: latin, dataset: AppData.dataset, macZone: .nepal)
            return CalendarCopies.changes(wanted: wanted, saved: saved.map { SavedCopy(id: "a", copy: $0) }, today: today, marked: [puja])
        }
        let toTimed = changes(from: nil, to: time)
        #expect(toTimed.add.count == 1 && toTimed.remove == ["a"])
        let toAllDay = changes(from: time, to: nil)
        #expect(toAllDay.add.isEmpty && toAllDay.remove.isEmpty)
    }

    @Test func aPastEventThatMovesTakesItsCopyWithIt() {
        let exam = event("Exam", BikramSambatDate(year: 2083, month: 8, day: 20), repeats: .never)
        let past = CalendarCopy(key: CalendarCopies.key(for: exam, on: exam.date), title: "Exam", date: GregorianDate(year: 2026, month: 12, day: 6), notes: "")
        let changes = { CalendarCopies.changes(wanted: [], saved: [SavedCopy(id: "past", copy: past)], today: today, marked: [exam]) }
        #expect(changes().remove.isEmpty)
        exam.date = BikramSambatDate(year: 2083, month: 9, day: 20)
        #expect(changes().remove == ["past"])
    }

    @Test func theCalendarFollowsTheSwitch() async throws {
        let source = FakeCalendarSource()
        let apple = AppleCalendarModel(source: source)
        let personal = PersonalEventsModel(container: try LocalStore.container(inMemory: true))
        let settings = DisplaySettingsModel(store: SettingsStore(defaults: try scratch.make()))
        let instant = try TestDates.utc(2026, 12, 18, 6, 0)
        let copies = AppleCalendarCopies(appleCalendar: apple, personalEvents: personal, settings: settings, now: { instant })

        #expect(await copies.sync() == 0, "nothing marked, so no calendar is made")
        var draft = EventDraft(date: BikramSambatDate(year: 2070, month: 10, day: 1), title: "Hajurba", repeats: .yearlyOnDate)
        draft.addsToAppleCalendar = true
        personal.add(draft)
        #expect(await copies.sync() == 2)
        #expect(source.savedCopies.map(\.copy.title) == ["Hajurba", "Hajurba"])
        #expect(await copies.sync() == 0, "a second pass changes nothing")

        let grid = try MonthGridModel.kartik2083()
        let window = CalendarWindowModel(grid: grid, appleCalendar: apple, personalEvents: personal)
        let event = try #require(personal.events.first)
        let toggle = try #require(window.appleCalendarSwitch(for: .personal(event)))
        #expect(toggle.wrappedValue)
        toggle.wrappedValue = false
        #expect(await copies.sync() == 2)
        #expect(source.savedCopies.isEmpty)
        #expect(window.appleCalendarSwitch(for: .publicHoliday) == nil)
    }

    @Test func theCalendarKeepsInStepOnItsOwn() async throws {
        let source = FakeCalendarSource()
        let personal = PersonalEventsModel(container: try LocalStore.container(inMemory: true))
        let settings = DisplaySettingsModel(store: SettingsStore(defaults: try scratch.make()))
        let instant = try TestDates.utc(2026, 12, 18, 6, 0)
        let copies = AppleCalendarCopies(
            appleCalendar: AppleCalendarModel(source: source), personalEvents: personal, settings: settings, now: { instant }
        )
        let loop = Task { await copies.keepSynced(settle: .zero) }
        defer { loop.cancel() }

        var draft = EventDraft(date: BikramSambatDate(year: 2070, month: 10, day: 1), title: "Hajurba", repeats: .yearlyOnDate)
        draft.addsToAppleCalendar = true
        let event = personal.add(draft)
        for _ in 0 ..< 300 where source.savedCopies.count != 2 { try await Task.sleep(for: .milliseconds(10)) }
        #expect(source.savedCopies.count == 2)

        var edited = EventDraft(event)
        edited.location = "Patan"
        personal.change(event, to: edited)
        for _ in 0 ..< 300 where source.savedCopies.first?.copy.location != "Patan" { try await Task.sleep(for: .milliseconds(10)) }
        #expect(source.savedCopies.map(\.copy.location) == ["Patan", "Patan"])

        personal.setShowsInAppleCalendar(false, for: event)
        for _ in 0 ..< 300 where !source.savedCopies.isEmpty { try await Task.sleep(for: .milliseconds(10)) }
        #expect(source.savedCopies.isEmpty)
    }

    @Test func withoutAccessNothingIsWritten() async throws {
        let source = FakeCalendarSource(access: .denied)
        let apple = AppleCalendarModel(source: source)
        let wanted = CalendarCopies.wanted([event("Hajurba", BikramSambatDate(year: 2070, month: 10, day: 1))],
                                           today: today, settings: latin, dataset: AppData.dataset)
        #expect(await apple.syncCopies(wanted, marked: [], today: today, timeZone: .nepal) == 0)
        #expect(source.copyWrites == 0)
    }
}
