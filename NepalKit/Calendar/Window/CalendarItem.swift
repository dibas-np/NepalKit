// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore
import SwiftUI

enum CalendarItem: Hashable {
    case festival(Festival)
    case publicHoliday
    case personal(PersonalEvent)
    case apple(AppleCalendarEvent)
}

extension CalendarItem: Identifiable {
    var id: Self { self }
}

struct CalendarItemDetail: Equatable {
    struct Fact: Hashable {
        let label: String
        let value: String
    }

    let title: String
    let kind: ObservanceKind
    let date: String
    let facts: [Fact]
    var notes: String?
    var schedule: [String] = []
    var location: String?
    var call: URL?
    var people: [EventAttendee] = []
    var calendar: String?
}

extension CalendarWindowModel {
    func appleCalendarSwitch(for item: CalendarItem) -> Binding<Bool>? {
        guard case let .personal(event) = item, let personalEvents else { return nil }
        return Binding(
            get: { event.showsInAppleCalendar },
            set: { personalEvents.setShowsInAppleCalendar($0, for: event) }
        )
    }

    func watchSwitch(for item: CalendarItem) -> Binding<Bool>? {
        guard case let .personal(event) = item, let personalEvents else { return nil }
        return Binding(
            get: { event.showsOnWatch },
            set: { personalEvents.setShowsOnWatch($0, for: event) }
        )
    }

    func detail(for item: CalendarItem, on day: MonthGridDay, settings: DisplaySettings) -> CalendarItemDetail {
        let dayDetail = grid.detail(for: day, settings: settings)
        let date = "\(dayDetail.bikramSambat) · \(dayDetail.gregorian)"
        typealias Fact = CalendarItemDetail.Fact
        switch item {
        case let .festival(festival):
            let other = festival.name(style: settings.monthNames == .nepali ? .transliterated : .nepali)
            var facts = [Fact(label: Strings.alsoCalledLabel, value: other)]
            if day.isNationwideHoliday {
                facts.append(Fact(label: Strings.holidayLabel, value: Strings.publicHoliday(.nationwide, monthNames: settings.monthNames)))
            }
            return CalendarItemDetail(title: festival.name(style: settings.monthNames), kind: .festival, date: date, facts: facts)
        case .publicHoliday:
            let facts = dayDetail.holidays.map { Fact(label: Strings.holidayLabel, value: $0) }
            return CalendarItemDetail(
                title: Strings.publicHoliday(.nationwide, monthNames: settings.monthNames), kind: .publicHoliday, date: date, facts: facts
            )
        case let .personal(event):
            var facts = [
                Fact(label: Strings.repeatLabel, value: Strings.repeatTitle(event.repeats, date: event.date, settings: settings)),
                Fact(
                    label: Strings.alertLabel,
                    value: event.time == nil ? EventAlert(daysBefore: event.alertDaysBefore).title : Strings.timedAlert(event.alertMinutesBefore)
                ),
            ]
            if !event.phoneNumber.isEmpty { facts.append(Fact(label: Strings.phoneLabel, value: event.phoneNumber)) }
            if event.showsInAppleCalendar { facts.append(Fact(label: Strings.appleCalendarLabel, value: Strings.shownValue)) }
            let call = EventNotes.conferenceLink(in: [event.location, event.notes])
            let span = event.span(on: day.bikramSambat, in: grid.timeZone, dataset: grid.dataset)
            return CalendarItemDetail(
                title: event.title, kind: .personalEvent, date: date, facts: facts, notes: event.notes.isEmpty ? nil : event.notes,
                schedule: span.map { [AppleCalendarModel.timeText(from: $0.start, to: $0.end, in: grid.timeZone)] } ?? [],
                location: event.location.isEmpty || event.location == call?.absoluteString ? nil : event.location, call: call
            )
        case let .apple(event):
            let more = appleCalendar?.details(of: event)
            let location = event.location.flatMap { $0.isEmpty ? nil : $0 }
            var schedule = [AppleCalendarModel.timeText(for: event, in: grid.timeZone)]
            if let recurrence = more?.recurrence { schedule.append(Strings.repeats(recurrence)) }
            schedule += (more?.alertsBefore ?? []).map(Strings.alertBefore)
            return CalendarItemDetail(
                title: event.title, kind: .appleCalendar(event.color), date: date, facts: [],
                notes: EventNotes.cleaned(event.notes), schedule: schedule, location: location,
                call: EventNotes.conferenceLink(in: [more?.url?.absoluteString, location, event.notes]),
                people: more?.attendees ?? [],
                calendar: appleCalendar?.calendars.first { $0.id == event.calendarID }?.title
            )
        }
    }
}
