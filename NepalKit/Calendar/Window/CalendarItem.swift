// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore

/// What a chip in the calendar stands for, to select and show in full.
enum CalendarItem: Hashable {
    case festival(Festival)
    case publicHoliday
    case personal(PersonalEvent)
    case apple(AppleCalendarEvent)
}

/// A calendar item in full: its title, its day and what else NepalKit knows.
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
}

extension CalendarWindowModel {
    /// `item` in full, as it falls on `day`.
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
                Fact(label: Strings.alertLabel, value: EventAlert(daysBefore: event.alertDaysBefore).title),
            ]
            if !event.phoneNumber.isEmpty { facts.append(Fact(label: Strings.phoneLabel, value: event.phoneNumber)) }
            if event.calendarEventIdentifier != nil { facts.append(Fact(label: Strings.appleCalendarLabel, value: Strings.addedValue)) }
            facts.append(Fact(label: Strings.appleWatchLabel, value: event.showsOnWatch ? Strings.shownValue : Strings.hiddenValue))
            return CalendarItemDetail(title: event.title, kind: .personalEvent, date: date, facts: facts)
        case let .apple(event):
            var facts: [Fact] = []
            if let calendar = appleCalendar?.calendars.first(where: { $0.id == event.calendarID }) {
                facts.append(Fact(label: Strings.calendarLabel, value: calendar.title))
            }
            facts.append(Fact(label: Strings.timeLabel, value: AppleCalendarModel.timeText(for: event, in: grid.timeZone)))
            if let location = event.location, !location.isEmpty { facts.append(Fact(label: Strings.locationLabel, value: location)) }
            let notes = event.notes.flatMap { $0.isEmpty ? nil : $0 }
            return CalendarItemDetail(title: event.title, kind: .appleCalendar(event.color), date: date, facts: facts, notes: notes)
        }
    }
}
