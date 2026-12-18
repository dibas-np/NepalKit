// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore

/// One date of a NepalKit event, as an all-day event in the NepalKit calendar.
/// Apple Calendar can't repeat by Bikram Sambat date or tithi, so each date is
/// its own copy.
struct CalendarCopy: Hashable {
    /// The event and date it stands for, kept in the copy's URL.
    let key: String
    let title: String
    let date: GregorianDate
    let notes: String
}

/// A copy already in the NepalKit calendar, with EventKit's identifier.
struct SavedCopy: Hashable {
    let id: String
    let copy: CalendarCopy
}

/// Works out which copies the NepalKit calendar should hold, and what to change
/// to get there. NepalKit only ever touches copies carrying its own key.
enum CalendarCopies {
    /// How far ahead the copies go; the rest are added as days pass.
    static let horizonDays = 730
    /// Enough dates for an event that repeats monthly over the horizon.
    static let mostDates = 26
    static let scheme = "nepalkit-copy"

    static func url(for key: String) -> URL? { URL(string: "\(scheme)://\(key)") }

    static func key(from url: URL?) -> String? {
        guard let url, url.scheme == scheme, let host = url.host() else { return nil }
        return host + url.path()
    }

    /// The copy key for `event` on `date`: when it was made, then the date.
    static func key(for event: PersonalEvent, on date: BikramSambatDate) -> String {
        "\(eventKey(of: event))/\(date.year)-\(date.month)-\(date.day)"
    }

    /// Every date of every event marked for Apple Calendar, from `today` through the horizon.
    static func wanted(
        _ events: [PersonalEvent], today: GregorianDate, settings: DisplaySettings, dataset: CalendarDataset
    ) -> [CalendarCopy] {
        guard let start = BikramSambatDate(today, in: dataset), let end = today.advanced(byDays: horizonDays) else { return [] }
        return events.filter(\.showsInAppleCalendar).flatMap { event in
            event.nextDates(from: start, count: mostDates, in: dataset).compactMap { date -> CalendarCopy? in
                guard let gregorian = GregorianDate(date, in: dataset), gregorian <= end else { return nil }
                return CalendarCopy(
                    key: key(for: event, on: date), title: event.title, date: gregorian,
                    notes: Strings.copyNotes(date.formatted(settings))
                )
            }
        }
    }

    /// The copies to add, and the saved ones to remove: from today on, any not
    /// wanted or changed since; before today, those of events no longer marked,
    /// so a birthday's past dates stay as history.
    static func changes(
        wanted: [CalendarCopy], saved: [SavedCopy], today: GregorianDate, marked: [PersonalEvent]
    ) -> (add: [CalendarCopy], remove: [String]) {
        let savedCopies = Set(saved.map(\.copy))
        let wantedSet = Set(wanted)
        let markedEvents = Set(marked.filter(\.showsInAppleCalendar).map { eventKey(of: $0) })
        var seen: Set<CalendarCopy> = []
        let remove = saved.filter { saved in
            let stays = saved.copy.date < today
                ? markedEvents.contains(eventKey(from: saved.copy.key))
                : wantedSet.contains(saved.copy)
            // A copy saved twice keeps one.
            return !stays || !seen.insert(saved.copy).inserted
        }.map(\.id)
        let add = wanted.filter { !savedCopies.contains($0) }
        return (add, remove)
    }

    private static func eventKey(of event: PersonalEvent) -> String {
        String(Int64(event.createdAt.timeIntervalSinceReferenceDate * 1000))
    }

    private static func eventKey(from key: String) -> String {
        String(key.prefix { $0 != "/" })
    }
}
