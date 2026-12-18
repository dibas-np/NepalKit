// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore
import Testing
@testable import NepalKit

/// Events and observances on the calendar, clicked as Calendar's events are.
@MainActor
struct CalendarItemTests {
    private let latin = DisplaySettings(digits: .latin, monthNames: .transliterated)
    private static let kartik4 = BikramSambatDate(year: 2083, month: 7, day: 4)

    /// Kartik 2083, with "First" and a nationwide holiday on the 4th.
    private func model(
        appleEvents: [AppleCalendarEvent] = [], details: [String: AppleEventDetails] = [:]
    ) throws -> (CalendarWindowModel, PersonalEventsModel) {
        let festivals = FestivalCalendar(years: [2083], entries: [Self.kartik4: [Festival(nepali: "क", english: "First")]])
        let holidays = PublicHolidayCalendar(years: [2083], entries: [Self.kartik4: [PublicHoliday(scope: .nationwide, nepali: "क")]])
        let source = FakeCalendarSource()
        source.storedEvents = appleEvents
        source.storedDetails = details
        let events = PersonalEventsModel(container: try LocalStore.container(inMemory: true))
        let model = CalendarWindowModel(
            grid: try MonthGridModel.kartik2083(festivals: festivals, holidays: holidays),
            appleCalendar: AppleCalendarModel(source: source), personalEvents: events
        )
        model.loadEvents()
        return (model, events)
    }

    @Test func aClickSelectsTheItemAndItsDayAndAnotherDayClearsIt() throws {
        let (model, _) = try model()
        let fourth = try model.grid.shownDay(4), fifth = try model.grid.shownDay(5)
        let item = try #require(model.chips(for: fourth, settings: latin).shown.first?.item)
        model.select(item, on: fourth)
        #expect(model.selectedItem == item && model.isSelected(fourth))
        model.select(fifth)
        #expect(model.selectedItem == nil && model.isSelected(fifth))
    }

    @Test func aFestivalAndAHolidaySayWhatNepalKitKnows() throws {
        let (model, _) = try model()
        let fourth = try model.grid.shownDay(4)
        let festival = model.detail(for: .festival(Festival(nepali: "क", english: "First")), on: fourth, settings: latin)
        #expect(festival.title == "First" && festival.kind == .festival && festival.date.contains("4 Kartik 2083"))
        #expect(festival.facts.map(\.label) == [Strings.alsoCalledLabel, Strings.holidayLabel])
        #expect(festival.facts.first?.value == "क")
        let holiday = model.detail(for: .publicHoliday, on: fourth, settings: latin)
        #expect(holiday.kind == .publicHoliday && !holiday.facts.isEmpty)
        #expect(!model.canDelete(.publicHoliday))
    }

    @Test func anOwnEventShowsHowItRepeatsAndAlerts() throws {
        let (model, events) = try model()
        let sixth = try model.grid.shownDay(6)
        var draft = EventDraft(date: sixth.bikramSambat, title: "Hajurba", repeats: .yearlyOnDate)
        draft.alert = .weekBefore
        let event = events.add(draft)
        let chip = try #require(model.chips(for: sixth, settings: latin).shown.last)
        #expect(chip.item == .personal(event))
        let detail = model.detail(for: .personal(event), on: sixth, settings: latin)
        #expect(detail.title == "Hajurba" && detail.kind == .personalEvent)
        #expect(detail.facts == [
            .init(label: Strings.repeatLabel, value: "Every year on 6 Kartik"),
            .init(label: Strings.alertLabel, value: Strings.alertWeekBefore),
            .init(label: Strings.appleWatchLabel, value: Strings.shownValue),
        ])
        #expect(model.canDelete(.personal(event)))
    }

    @Test func anAppleCalendarEventShowsWhatCalendarShows() throws {
        let start = try TestDates.utc(2026, 10, 23, 18, 15)
        let catchUp = AppleCalendarEvent(
            id: "catch-up", title: "Weekly catch-up", calendarID: "work", color: .green, start: start,
            end: start.addingTimeInterval(45 * 60), isAllDay: false, location: "Thamel",
            notes: "-::~:~::~:~::~:~::~:~::~:~::-\nJoin with Google Meet: https://meet.google.com/abc-defg-hij\n\n\n\nPlease do not edit this section.\n-::~:~::~:~::~:~::~:~::~:~::-"
        )
        let details = AppleEventDetails(
            recurrence: EventRecurrence(frequency: .weekly), alertsBefore: [600],
            attendees: [EventAttendee(name: "Asha", response: .accepted), EventAttendee(name: "Bikash", response: .pending)]
        )
        let (model, _) = try model(appleEvents: [catchUp], details: ["catch-up": details])
        let day = try #require(model.grid.shownDays.first { $0.gregorian == GregorianDate(year: 2026, month: 10, day: 24) })
        #expect(model.chips(for: day, settings: latin).shown.last?.item == .apple(catchUp))
        let detail = model.detail(for: .apple(catchUp), on: day, settings: latin)
        #expect(detail.title == "Weekly catch-up")
        #expect(detail.schedule.dropFirst() == ["Repeats weekly", "Alert 10 minutes before start"])
        #expect(detail.location == "Thamel" && detail.calendar == "Work")
        #expect(detail.call == URL(string: "https://meet.google.com/abc-defg-hij"))
        #expect(detail.people.map(\.name) == ["Asha", "Bikash"])
        #expect(detail.notes == "Join with Google Meet: https://meet.google.com/abc-defg-hij")
        #expect(!model.canDelete(.apple(catchUp)))
    }

    @Test func deleteRemovesAnOwnEventAtOnceOrAsksFirstWhenItRepeats() throws {
        let (model, events) = try model()
        let sixth = try model.grid.shownDay(6)
        let exam = events.add(EventDraft(date: sixth.bikramSambat, title: "Exam"))
        let birthday = events.add(EventDraft(date: sixth.bikramSambat, title: "Birthday", repeats: .yearlyOnDate))

        model.select(.personal(exam), on: sixth)
        model.deleteSelectedEvent()
        #expect(events.events(on: sixth.bikramSambat).map(\.title) == ["Birthday"])
        #expect(model.selectedItem == nil && model.eventToConfirmDeleting == nil)

        model.select(.personal(birthday), on: sixth)
        model.deleteSelectedEvent()
        #expect(model.eventToConfirmDeleting === birthday)
        #expect(events.events(on: sixth.bikramSambat).count == 1)
        model.delete(birthday)
        #expect(events.events(on: sixth.bikramSambat).isEmpty && model.eventToConfirmDeleting == nil && model.selectedItem == nil)

        // Nothing happens with no own event selected.
        model.select(.publicHoliday, on: try model.grid.shownDay(4))
        model.deleteSelectedEvent()
        #expect(model.eventToConfirmDeleting == nil)
    }

    @Test func aDayIsSharedAsAPictureDrawnOnlyWhenShared() async throws {
        let (model, _) = try model()
        let day = try model.grid.shownDay(4)
        let picture = DaySharePicture(detail: model.grid.detail(for: day, settings: latin), tithi: "Shukla Tritiya")
        let png = try await picture.exported(as: .png)
        #expect(png.starts(with: [0x89, 0x50, 0x4E, 0x47]))
    }
}
