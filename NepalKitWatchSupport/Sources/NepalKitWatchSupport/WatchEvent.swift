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

    public init(
        key: String, title: String, date: BikramSambatDate, repeats: EventRepeat = .never, lunarDay: LunarDay? = nil,
        alertDaysBefore: Int? = nil
    ) {
        self.key = key
        self.title = title
        self.date = date
        self.repeats = repeats
        self.lunarDay = lunarDay
        self.alertDaysBefore = alertDaysBefore
    }

    init(_ event: PersonalEvent) {
        self.init(
            key: String(Int64(event.createdAt.timeIntervalSinceReferenceDate * 1000)), title: event.title, date: event.date,
            repeats: event.repeats, lunarDay: event.lunarDay, alertDaysBefore: event.alertDaysBefore
        )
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
