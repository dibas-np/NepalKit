// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore
import SwiftData

/// A birthday or other date saved in NepalKit on the Mac and marked to show on
/// the Watch.
public struct WatchEvent: Hashable, Sendable {
    /// Stable across devices, from when the event was made, as the Mac keys it.
    public let key: String
    public let title: String
    public let date: BikramSambatDate
    public let repeats: EventRepeat
    public let lunarDay: LunarDay?
    public let alertDaysBefore: Int?
    /// Nil for an all-day event.
    public let time: EventTime?
    /// The alert of an event with a time.
    public let alertMinutesBefore: Int?

    public init(
        key: String, title: String, date: BikramSambatDate, repeats: EventRepeat = .never, lunarDay: LunarDay? = nil,
        alertDaysBefore: Int? = nil, time: EventTime? = nil, alertMinutesBefore: Int? = nil
    ) {
        self.key = key
        self.title = title
        self.date = date
        self.repeats = repeats
        self.lunarDay = lunarDay
        self.alertDaysBefore = alertDaysBefore
        self.time = time
        self.alertMinutesBefore = alertMinutesBefore
    }

    init(_ event: PersonalEvent) {
        self.init(
            key: String(Int64(event.createdAt.timeIntervalSinceReferenceDate * 1000)), title: event.title, date: event.date,
            repeats: event.repeats, lunarDay: event.lunarDay, alertDaysBefore: event.alertDaysBefore,
            time: event.time, alertMinutesBefore: event.alertMinutesBefore
        )
    }

    struct Occurrence {
        /// The day in Nepal, where an event in another zone can fall a day earlier or later.
        let date: BikramSambatDate
        let gregorian: GregorianDate
        /// Nil for an all-day event.
        let start: Date?

        /// "19:00", in Nepal Time.
        func timeText(digits: DigitScript) -> String? {
            start.map { digits.formatTime($0, in: .nepal, twentyFourHour: true, showsSeconds: false) }
        }
    }

    /// Up to `count` occurrences on or after `today` in Nepal.
    func occurrences(from today: GregorianDate, count: Int, in dataset: CalendarDataset = .bundled) -> [Occurrence] {
        guard let first = BikramSambatDate(today, in: dataset) else { return [] }
        guard let time else {
            return nextDates(from: first, count: count, in: dataset).compactMap { date in
                GregorianDate(date, in: dataset).map { Occurrence(date: date, gregorian: $0, start: nil) }
            }
        }
        let early = today.advanced(byDays: -1).flatMap { BikramSambatDate($0, in: dataset) } ?? first
        let found = nextDates(from: early, count: count + 1, in: dataset).compactMap { date -> Occurrence? in
            guard let start = time.span(startingOn: date, in: dataset)?.start, let day = GregorianDate.today(now: start, timeZone: .nepal),
                  day >= today, let shown = BikramSambatDate(day, in: dataset)
            else { return nil }
            return Occurrence(date: shown, gregorian: day, start: start)
        }
        return Array(found.prefix(count))
    }

    /// Up to `count` dates on or after `from`.
    public func nextDates(from: BikramSambatDate, count: Int, in dataset: CalendarDataset = .bundled) -> [BikramSambatDate] {
        repeats.dates(startingOn: date, lunarDay: lunarDay, from: from, count: count, in: dataset)
    }

    /// The events in `container` that show on the Watch, oldest first, or none
    /// while the store can't open.
    @MainActor
    public static func stored(in container: ModelContainer?) -> [WatchEvent] {
        let descriptor = FetchDescriptor<PersonalEvent>(predicate: #Predicate { $0.showsOnWatch }, sortBy: [SortDescriptor(\.createdAt)])
        return ((try? container?.mainContext.fetch(descriptor)) ?? []).map(WatchEvent.init)
    }
}
