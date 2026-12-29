// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore

/// Apple Calendar can't repeat by Bikram Sambat date or tithi, so each date is
/// its own copy.
struct CalendarCopy: Hashable {
    let key: String
    let title: String
    let date: GregorianDate
    let notes: String
    var location = ""
    /// Nil for an all-day event.
    var span: DateInterval?
}

struct SavedCopy: Hashable {
    let id: String
    let copy: CalendarCopy
}

enum CalendarCopies {
    static let horizonDays = 730
    static let mostDates = 27
    static let scheme = "nepalkit-copy"

    static func url(for key: String) -> URL? { URL(string: "\(scheme)://\(key)") }

    static func key(from url: URL?) -> String? {
        guard let url, url.scheme == scheme, let host = url.host() else { return nil }
        return host + url.path()
    }

    static func key(for event: PersonalEvent, on date: BikramSambatDate) -> String {
        "\(eventKey(of: event))/\(date.year)-\(date.month)-\(date.day)"
    }

    static func wanted(
        _ events: [PersonalEvent], today: GregorianDate, settings: DisplaySettings, dataset: CalendarDataset,
        macZone: TimeZone = .current
    ) -> [CalendarCopy] {
        guard let end = today.advanced(byDays: horizonDays) else { return [] }
        return events.filter(\.showsInAppleCalendar).flatMap { event in
            guard let start = firstDate(on: today, isTimed: event.time != nil, in: dataset) else { return [CalendarCopy]() }
            return event.nextDates(from: start, count: mostDates, in: dataset).compactMap { date -> CalendarCopy? in
                guard let gregorian = GregorianDate(date, in: dataset), gregorian <= end else { return nil }
                // Apple Calendar's copy is read back on the Mac's clock, so its day has to be the Mac's too.
                let span = event.time?.span(startingOn: date, in: dataset)
                return CalendarCopy(
                    key: key(for: event, on: date), title: event.title,
                    date: span.flatMap { GregorianDate.today(now: $0.start, timeZone: macZone) } ?? gregorian,
                    notes: [event.notes, Strings.copyNotes(date.formatted(settings))].filter { !$0.isEmpty }.joined(separator: "\n\n"),
                    location: event.location, span: span
                )
            }
        }
    }

    static func changes(
        wanted: [CalendarCopy], saved: [SavedCopy], today: GregorianDate, marked: [PersonalEvent],
        dataset: CalendarDataset = AppData.dataset
    ) -> (add: [CalendarCopy], remove: [String]) {
        // Past the last supported year nothing is wanted, but the copies there are still good.
        guard BikramSambatDate(today, in: dataset) != nil else { return ([], []) }
        let savedCopies = Set(saved.map(\.copy))
        let wantedSet = Set(wanted)
        let markedEvents = Dictionary(marked.filter(\.showsInAppleCalendar).map { (eventKey(of: $0), $0) }) { first, _ in first }
        var seen: Set<CalendarCopy> = []
        let remove = saved.filter { saved in
            let stays: Bool
            let event = markedEvents[eventKey(from: saved.copy.key)]
            let isTimed = event.map { $0.time != nil } ?? (saved.copy.span != nil)
            if let date = date(from: saved.copy.key), let first = firstDate(on: today, isTimed: isTimed, in: dataset), date < first {
                stays = event.map { $0.repeats != .never || $0.date == date } ?? false
            } else {
                stays = wantedSet.contains(saved.copy)
            }
            return !stays || !seen.insert(saved.copy).inserted
        }.map(\.id)
        let add = wanted.filter { !savedCopies.contains($0) }
        return (add, remove)
    }

    /// The first date that isn't history yet. An event with a time can be in a zone
    /// where it is still yesterday.
    private static func firstDate(on today: GregorianDate, isTimed: Bool, in dataset: CalendarDataset) -> BikramSambatDate? {
        let yesterday = isTimed ? today.advanced(byDays: -1).flatMap { BikramSambatDate($0, in: dataset) } : nil
        return yesterday ?? BikramSambatDate(today, in: dataset)
    }

    private static func date(from key: String) -> BikramSambatDate? {
        let parts = key.split(separator: "/").last?.split(separator: "-").compactMap { Int($0) } ?? []
        return parts.count == 3 ? BikramSambatDate(year: parts[0], month: parts[1], day: parts[2]) : nil
    }

    static func eventKey(of event: PersonalEvent) -> String {
        String(Int64(event.createdAt.timeIntervalSinceReferenceDate * 1000))
    }

    private static func eventKey(from key: String) -> String {
        String(key.prefix { $0 != "/" })
    }
}
