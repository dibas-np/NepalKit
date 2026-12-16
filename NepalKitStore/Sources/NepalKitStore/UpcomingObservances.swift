// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore

/// A coming day with festivals or a public holiday, as the widgets list them.
public struct UpcomingObservance: Hashable, Sendable {
    public let date: BikramSambatDate
    public let gregorian: GregorianDate
    public let festivals: [Festival]
    public let isPublicHoliday: Bool
    public let daysAway: Int
}

public enum UpcomingObservances {
    /// The next `count` days after `today` with an observance, looking up to `horizon` days ahead.
    public static func next(
        _ count: Int, after today: GregorianDate, horizon: Int = 400, dataset: CalendarDataset = .bundled,
        festivals: FestivalCalendar = .panchanga, holidays: PublicHolidayCalendar = .gazette
    ) -> [UpcomingObservance] {
        var found: [UpcomingObservance] = []
        for daysAway in 1 ... max(1, horizon) where found.count < count {
            guard let gregorian = today.advanced(byDays: daysAway), let date = BikramSambatDate(gregorian, in: dataset) else { break }
            let names = holidays.observances(on: date, festivals: festivals)
            let isHoliday = holidays.isNationwideHoliday(date)
            guard !names.isEmpty || isHoliday else { continue }
            found.append(UpcomingObservance(date: date, gregorian: gregorian, festivals: names, isPublicHoliday: isHoliday, daysAway: daysAway))
        }
        return found
    }

    /// The days from `today` to the next time `english` names a festival, and that date.
    public static func countdown(
        to english: String, from today: GregorianDate, dataset: CalendarDataset = .bundled, festivals: FestivalCalendar = .panchanga,
        holidays: PublicHolidayCalendar = .gazette
    ) -> UpcomingObservance? {
        guard let start = BikramSambatDate(today, in: dataset) else { return nil }
        let days = Set(festivals.allEntries.map(\.day)).union(holidays.allEntries.map(\.day)).filter { $0 >= start }.sorted()
        for day in days {
            let names = holidays.observances(on: day, festivals: festivals)
            guard names.contains(where: { $0.english == english }), let gregorian = GregorianDate(day, in: dataset),
                  let todayNoon = today.noonUTC, let dayNoon = gregorian.noonUTC
            else { continue }
            let away = Int((dayNoon.timeIntervalSince(todayNoon) / 86_400).rounded())
            return UpcomingObservance(date: day, gregorian: gregorian, festivals: names, isPublicHoliday: holidays.isNationwideHoliday(day),
                                      daysAway: away)
        }
        return nil
    }
}
