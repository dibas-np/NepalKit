// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore
import Testing
@testable import NepalKit

@MainActor
struct CalendarItemTests {
    private let latin = DisplaySettings(digits: .latin, monthNames: .transliterated)
    private static let kartik4 = BikramSambatDate(year: 2083, month: 7, day: 4)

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

    @Test func anEventFromThePopoverOpensWithItsDetailsOnAChipThatShows() throws {
        let (model, events) = try model()
        let fourth = try model.grid.shownDay(4)
        for title in ["One", "Two", "Three"] { events.add(EventDraft(date: fourth.bikramSambat, title: title)) }
        let third = CalendarItem.personal(try #require(events.events.last))
        #expect(!model.chips(for: fourth, settings: latin).shown.contains { $0.item == third })

        model.viewMode = .year
        model.grid.showPreviousMonth()
        model.open(third, on: fourth.bikramSambat)
        #expect(model.viewMode == .month && model.grid.shown.month == 7)
        #expect(model.itemToOpen == third)
        model.hideDetails()
        model.showItemToOpen()
        #expect(model.itemToOpen == nil)
        #expect(model.selectedItem == third && model.showsDetails(of: third, on: fourth))
        #expect(try !model.showsDetails(of: third, on: model.grid.shownDay(5)))
        let chips = model.chips(for: fourth, settings: latin)
        #expect(chips.shown.last?.item == third && chips.shown.count == 3 && chips.more == 2)

        model.step(1)
        model.step(-1)
        #expect(!model.showsDetails(of: third, on: fourth), "coming back to the month doesn't open them again")
    }

    @Test func deleteLeavesAnEventAloneOnceTheDayChanges() throws {
        let (model, events) = try model()
        let fourth = try model.grid.shownDay(4)
        events.add(EventDraft(date: fourth.bikramSambat, title: "One"))
        let item = CalendarItem.personal(try #require(events.events.first))
        let moves: [(CalendarWindowModel) -> Void] = [
            { $0.viewMode = .day; $0.step(1) },
            { $0.viewMode = .week; $0.step(1) },
            { $0.viewMode = .month; $0.step(1) },
            { $0.showToday(now: AppData.previewInstant) },
            { $0.go(to: BikramSambatDate(year: 2083, month: 7, day: 9)) },
        ]
        for move in moves {
            model.open(fourth.bikramSambat)
            model.select(item, on: fourth)
            move(model)
            model.deleteSelectedEvent()
            #expect(model.selectedItem == nil)
        }
        model.open(fourth.bikramSambat)
        #expect(events.events.count == 1)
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
        #expect(!model.canChange(.publicHoliday))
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
        ])
        #expect(model.canChange(.personal(event)))

        let onWatch = try #require(model.watchSwitch(for: .personal(event)))
        #expect(onWatch.wrappedValue)
        onWatch.wrappedValue = false
        #expect(!event.showsOnWatch)
        #expect(model.watchSwitch(for: .publicHoliday) == nil)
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
        #expect(model.canChange(.apple(catchUp)))
    }

    @Test func deleteRemovesAnOwnEventAtOnceOrAsksFirstWhenItRepeats() throws {
        let (model, events) = try model()
        let sixth = try model.grid.shownDay(6)
        let exam = events.add(EventDraft(date: sixth.bikramSambat, title: "Exam"))
        let birthday = events.add(EventDraft(date: sixth.bikramSambat, title: "Birthday", repeats: .yearlyOnDate))

        model.select(.personal(exam), on: sixth)
        model.deleteSelectedEvent()
        #expect(events.events(on: sixth.bikramSambat).map(\.title) == ["Birthday"])
        #expect(model.selectedItem == nil && model.itemToConfirmDeleting == nil)

        model.select(.personal(birthday), on: sixth)
        model.deleteSelectedEvent()
        #expect(model.itemToConfirmDeleting == .personal(birthday))
        #expect(events.events(on: sixth.bikramSambat).count == 1)
        model.delete(.personal(birthday))
        #expect(events.events(on: sixth.bikramSambat).isEmpty && model.itemToConfirmDeleting == nil && model.selectedItem == nil)

        model.select(.publicHoliday, on: try model.grid.shownDay(4))
        model.deleteSelectedEvent()
        #expect(model.itemToConfirmDeleting == nil)
    }

    @Test func anEventStartedElsewhereOpensTheSheetOnThatDay() async throws {
        let (model, events) = try model()
        model.viewMode = .year
        let day = BikramSambatDate(year: 2083, month: 9, day: 14)
        model.startEvent(on: day, title: "Tamu Lhosar")
        #expect(model.showsNewEventSheet && model.viewMode == .month && model.selected?.bikramSambat == day)
        var draft = model.newEventDraft()
        #expect(draft.title == "Tamu Lhosar" && draft.date == day && draft.addsToAppleCalendar)

        draft.date = BikramSambatDate(year: 2083, month: 10, day: 2)
        await model.addEvent(draft, settings: latin)
        #expect(events.events.count == 1 && model.selected?.bikramSambat == draft.date, "the calendar shows where it went")

        model.startEvent(on: Self.kartik4, title: "Second")
        #expect(model.newEventDraft().title == "Tamu Lhosar", "an open sheet keeps what is in it")

        model.startedEvent = nil
        #expect(model.newEventDraft().title.isEmpty && !model.newEventDraft().addsToAppleCalendar)
    }

    @Test func anOwnEventHasAPlaceOrACallAndNotes() throws {
        let (model, events) = try model()
        let day = try model.grid.shownDay(6)
        var draft = EventDraft(date: day.bikramSambat, title: "Puja")
        draft.location = " Patan Durbar Square "
        draft.notes = "Bring marigolds\n"
        let puja = events.add(draft)
        #expect(EventDraft(puja).location == "Patan Durbar Square")
        let place = model.detail(for: .personal(puja), on: day, settings: latin)
        #expect(place.location == "Patan Durbar Square" && place.call == nil && place.notes == "Bring marigolds")

        draft.location = "https://meet.google.com/abc-defg-hij"
        model.change(puja, to: draft)
        let call = model.detail(for: .personal(puja), on: day, settings: latin)
        #expect(call.call == URL(string: "https://meet.google.com/abc-defg-hij") && call.location == nil)

        draft.location = ""
        draft.notes = ""
        model.change(puja, to: draft)
        let plain = model.detail(for: .personal(puja), on: day, settings: latin)
        #expect(plain.location == nil && plain.call == nil && plain.notes == nil)
    }

    @Test func quickAddKeepsWhatWasAlreadyFilledIn() {
        var draft = EventDraft(date: Self.kartik4)
        draft.location = "Patan"
        draft.addsToAppleCalendar = true
        draft.take(EventDraft(date: BikramSambatDate(year: 2083, month: 9, day: 1), title: "Puja", repeats: .yearlyOnTithi))
        #expect(draft.title == "Puja" && draft.repeats == .yearlyOnTithi && draft.date.month == 9)
        #expect(draft.location == "Patan" && draft.addsToAppleCalendar)
    }

    @Test func anOwnEventIsEditedInPlace() throws {
        let (model, events) = try model()
        var draft = EventDraft(date: Self.kartik4, title: "Exam", repeats: .yearlyOnTithi)
        draft.tithiDay = 11
        draft.alert = .weekBefore
        let event = events.add(draft)
        #expect(EventDraft(event) == draft, "the sheet opens with what was saved")

        var edited = EventDraft(event)
        edited.title = "Final exam"
        edited.repeats = .never
        edited.date = BikramSambatDate(year: 2083, month: 8, day: 2)
        model.change(event, to: edited)
        #expect(events.events.count == 1 && event.title == "Final exam" && event.lunarDay == nil)
        #expect(model.grid.shown.month == 8 && model.selected?.bikramSambat == edited.date)
    }

    @Test func anAppleCalendarEventIsEditedAndDeletedAfterAsking() throws {
        let start = try TestDates.utc(2026, 10, 21, 4, 0)
        let event = AppleCalendarEvent(id: "puja", title: "Puja", calendarID: "home", color: .blue, start: start,
                                       end: start.addingTimeInterval(3600), isAllDay: false)
        let source = FakeCalendarSource()
        source.storedEvents = [event]
        let model = CalendarWindowModel(grid: try MonthGridModel.kartik2083(), appleCalendar: AppleCalendarModel(source: source))
        model.loadEvents()
        #expect(model.firstDay(of: event) == Self.kartik4)

        model.change(event, to: AppleEventForm(title: " Tika ", location: "Patan", notes: "", date: BikramSambatDate(year: 2083, month: 7, day: 2)))
        #expect(source.edits == [AppleEventEdit(title: "Tika", location: "Patan", notes: "", daysMoved: -2)])
        #expect(!model.changeFailed && model.selected?.bikramSambat.day == 2)

        model.select(.apple(event), on: try model.grid.shownDay(4))
        model.deleteSelectedEvent()
        #expect(model.itemToConfirmDeleting == .apple(event) && source.storedEvents.count == 1)
        source.writeFails = true
        model.delete(.apple(event))
        #expect(model.changeFailed && source.storedEvents.count == 1)
        source.writeFails = false
        model.delete(.apple(event))
        #expect(!model.changeFailed && source.storedEvents.isEmpty && model.selectedItem == nil)

        source.readOnlyCalendars = ["home"]
        model.select(.apple(event), on: try model.grid.shownDay(4))
        model.deleteSelectedEvent()
        #expect(!model.canChange(.apple(event)) && model.itemToConfirmDeleting == nil)
    }

    @Test func aDayIsSharedAsAPictureDrawnOnlyWhenShared() async throws {
        let (model, _) = try model()
        let day = try model.grid.shownDay(4)
        let picture = DaySharePicture(detail: model.grid.detail(for: day, settings: latin), tithi: "Shukla Tritiya")
        let png = try await picture.exported(as: .png)
        #expect(png.starts(with: [0x89, 0x50, 0x4E, 0x47]))
    }
}
