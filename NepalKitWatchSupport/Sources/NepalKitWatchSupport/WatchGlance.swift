// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore

/// What the month-ring and festival complications show for one Nepal day, and
/// how strongly the Smart Stack should raise them.
public struct WatchGlance: Hashable, Sendable {
    public let day: Int
    public let monthLength: Int
    /// "२९".
    public let dayText: String
    /// "मंसिर".
    public let monthName: String
    /// "२९ मंसिर २०८३".
    public let dateText: String
    /// "क्रिसमस डे in १० days", or nil with nothing ahead.
    public let nextFestival: String?
    /// "29 Mangsir 2083, Christmas in 10 days", for VoiceOver.
    public let spoken: String
    /// 1 on the last day of a month, the eve of a festival or the day of one of
    /// the person's events, low otherwise.
    public let relevance: Float

    public var monthProgress: Double { Double(day) / Double(monthLength) }

    public static let highRelevance: Float = 1
    public static let lowRelevance: Float = 0.1

    /// The glance for the Nepal day at `instant`, or nil outside the dataset.
    /// `eventDays` are the Nepal days with one of the person's events.
    public static func at(
        _ instant: Date, settings: DisplaySettings, eventDays: Set<GregorianDate> = [], dataset: CalendarDataset = .bundled
    ) -> WatchGlance? {
        guard let gregorian = GregorianDate.today(now: instant, timeZone: .nepal), let today = BikramSambatDate(gregorian, in: dataset),
              let lengths = dataset.monthLengths(for: today.year), lengths.indices.contains(today.month - 1)
        else { return nil }
        let next = UpcomingObservances.next(1, after: gregorian, dataset: dataset).first
        let festival = next.map { observance in
            (observance.festivals.first.map { $0.name(style: settings.monthNames) } ?? WatchDayCopy.publicHoliday, observance.daysAway)
        }
        let spokenFestival = next.map { observance in
            let name = observance.festivals.first.map { $0.name(style: .transliterated) } ?? WatchDayCopy.publicHoliday
            return "\(name) \(WatchDayCopy.relative(observance.daysAway, digits: .latin))"
        }
        let monthLength = lengths[today.month - 1]
        let isHigh = today.day == monthLength || next?.daysAway == 1 || eventDays.contains(gregorian)
        return WatchGlance(
            day: today.day, monthLength: monthLength, dayText: settings.digits.format(today.day),
            monthName: BikramSambatDate.monthName(today.month, style: settings.monthNames),
            dateText: today.formatted(settings),
            nextFestival: festival.map { "\($0.0) \(WatchDayCopy.relative($0.1, digits: settings.digits))" },
            spoken: ([today.formatted(DisplaySettings(digits: .latin, monthNames: .transliterated))] + [spokenFestival].compactMap(\.self))
                .joined(separator: ", "),
            relevance: isHigh ? highRelevance : lowRelevance
        )
    }

    /// `now`, then each Nepal midnight for `days` days: when the glance changes.
    public static func entryDates(from now: Date, days: Int = 7) -> [Date] {
        var dates = [now]
        while dates.count <= days, let next = TimeZone.nepal.nextMidnight(after: dates[dates.count - 1]) {
            dates.append(next)
        }
        return dates
    }
}
