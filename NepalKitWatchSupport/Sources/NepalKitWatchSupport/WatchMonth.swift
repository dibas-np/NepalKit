// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore

/// A Bikram Sambat month laid out for the Watch's Month page.
public struct WatchMonth: Hashable, Sendable, Identifiable {
    public struct Day: Hashable, Sendable {
        public let day: Int
        public let text: String
        public let isWeeklyHoliday: Bool
        public let isToday: Bool
        public let isHoliday: Bool
        public let hasFestival: Bool
        /// "15 Poush, Saturday, public holiday", in Latin script for VoiceOver.
        public let spoken: String
    }

    public let year: Int
    public let month: Int
    /// "पुस २०८३".
    public let title: String
    /// "Poush 2083", for VoiceOver.
    public let spokenTitle: String
    /// One-letter weekday headings, Sunday first.
    public let weekdays: [String]
    /// The month's days in weekday columns, nil for the blanks before day 1.
    public let cells: [Day?]

    public var id: Int { year * 12 + month }

    /// The month, or nil outside the dataset.
    public init?(
        year: Int, month: Int, today: BikramSambatDate?, settings: DisplaySettings, dataset: CalendarDataset = .bundled,
        festivals: FestivalCalendar = .panchanga, holidays: PublicHolidayCalendar = .gazette
    ) {
        guard let lengths = dataset.monthLengths(for: year), lengths.indices.contains(month - 1),
              let start = GregorianDate(BikramSambatDate(year: year, month: month, day: 1), in: dataset),
              let firstWeekday = start.weekday
        else { return nil }
        let spoken = DisplaySettings(digits: .latin, monthNames: .transliterated)
        self.year = year
        self.month = month
        title = "\(BikramSambatDate.monthName(month, style: settings.monthNames)) \(settings.digits.format(year))"
        spokenTitle = "\(BikramSambatDate.monthName(month, style: .transliterated)) \(year)"
        weekdays = BikramSambatDate.weekdayNames(style: settings.monthNames).map { String($0.prefix(1)) }
        let blanks: [Day?] = Array(repeating: nil, count: firstWeekday - 1)
        cells = blanks + (1 ... lengths[month - 1]).map { day in
            let date = BikramSambatDate(year: year, month: month, day: day)
            let weekday = (firstWeekday - 1 + day - 1) % 7 + 1
            let isHoliday = holidays.isNationwideHoliday(date)
            let hasFestival = !holidays.observances(on: date, festivals: festivals).isEmpty
            let marks = [
                BikramSambatDate.weekdayName(weekday, style: .transliterated),
                isHoliday ? WatchDayCopy.publicHoliday.lowercased() : hasFestival ? WatchDayCopy.festival.lowercased() : nil,
                date == today ? WatchDayCopy.todayLabel.lowercased() : nil,
            ].compactMap(\.self)
            return Day(
                day: day, text: settings.digits.format(day), isWeeklyHoliday: start.advanced(byDays: day - 1)?.isWeeklyHoliday ?? false,
                isToday: date == today, isHoliday: isHoliday, hasFestival: hasFestival,
                spoken: ([date.formatted(spoken, includesYear: false)] + marks).joined(separator: ", ")
            )
        }
    }

    /// Whether a weekday column, 0 for Sunday, is in the month's weekend.
    public func isWeeklyHolidayColumn(_ column: Int) -> Bool {
        (cells[column] ?? cells[column + 7])?.isWeeklyHoliday ?? false
    }

    /// The months from `before` months ahead of `today`'s to `after` months past it,
    /// as far as the dataset reaches.
    public static func months(
        around today: BikramSambatDate, before: Int = 6, after: Int = 12, settings: DisplaySettings, dataset: CalendarDataset = .bundled
    ) -> [WatchMonth] {
        (-before ... after).compactMap { offset in
            let index = today.year * 12 + today.month - 1 + offset
            return WatchMonth(year: index / 12, month: index % 12 + 1, today: today, settings: settings, dataset: dataset)
        }
    }
}
