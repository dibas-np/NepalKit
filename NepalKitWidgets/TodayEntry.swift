// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore
import WidgetKit

/// What the Today widget shows at one moment.
struct TodayEntry: TimelineEntry {
    let date: Date
    let today: BikramSambatDate?
    let gregorian: GregorianDate?
    let settings: DisplaySettings
    let timeZone: TimeZone
    let upcoming: [UpcomingObservance]

    init(date: Date, defaults: UserDefaults = AppGroup.defaults) {
        self.date = date
        settings = SharedSettings.display(in: defaults)
        timeZone = SharedSettings.timeZone(in: defaults)
        gregorian = GregorianDate.today(now: date, timeZone: timeZone)
        today = gregorian.flatMap { BikramSambatDate($0) }
        upcoming = gregorian.map { UpcomingObservances.next(3, after: $0) } ?? []
    }

    var weekday: String? {
        today?.weekday().flatMap { BikramSambatDate.weekdayName($0, style: settings.monthNames) }
    }

    var link: URL? { today.map { AppLink.calendar($0).url } }
}

/// A new entry at each midnight, when the date changes.
struct TodayProvider: TimelineProvider {
    func placeholder(in context: Context) -> TodayEntry { TodayEntry(date: .now) }

    func getSnapshot(in context: Context, completion: @escaping (TodayEntry) -> Void) {
        completion(TodayEntry(date: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TodayEntry>) -> Void) {
        let entry = TodayEntry(date: .now)
        let next = entry.timeZone.nextMidnight(after: entry.date) ?? entry.date.addingTimeInterval(3600)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}
