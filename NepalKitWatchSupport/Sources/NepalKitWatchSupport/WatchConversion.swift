// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore

/// The Watch's Convert page: a date picked in one calendar, shown in the other.
public struct WatchConversion: Hashable, Sendable {
    public enum Direction: Hashable, Sendable {
        case toGregorian
        case toBikramSambat
    }

    /// The other calendar's date, and how far it is from today.
    public struct Answer: Hashable, Sendable {
        /// "शुक्र, १५ January २०२७" or "शुक्र, १ माघ २०८३".
        public let text: String
        /// "in 31 days".
        public let relative: String
        /// The same, in Latin script for VoiceOver.
        public let spoken: String
    }

    public private(set) var direction: Direction
    public private(set) var year: Int
    public private(set) var month: Int
    public private(set) var day: Int

    /// Starts at `today`, picked in Bikram Sambat.
    public init(today: GregorianDate, dataset: CalendarDataset = .bundled) {
        direction = .toBikramSambat
        (year, month, day) = (today.year, today.month, today.day)
        if let bikramSambat = BikramSambatDate(today, in: dataset) {
            direction = .toGregorian
            (year, month, day) = (bikramSambat.year, bikramSambat.month, bikramSambat.day)
        }
    }

    /// The years the picker offers in the picked calendar.
    public func years(in dataset: CalendarDataset = .bundled) -> ClosedRange<Int> {
        switch direction {
        case .toGregorian:
            return dataset.supportedRange
        case .toBikramSambat:
            guard let start = dataset.gregorianStart, let end = dataset.gregorianEnd else { return year ... year }
            return start.year ... end.year
        }
    }

    /// How many days the picked month has.
    public func dayCount(in dataset: CalendarDataset = .bundled) -> Int {
        switch direction {
        case .toGregorian: dataset.monthLengths(for: year).flatMap { $0.indices.contains(month - 1) ? $0[month - 1] : nil } ?? 30
        case .toBikramSambat: GregorianDate.daysInMonth(year: year, month: month) ?? 30
        }
    }

    /// The picked calendar's name for month 1 through 12, short enough for a
    /// third of the screen: "पुस", "Feb".
    public func monthName(_ month: Int, settings: DisplaySettings) -> String {
        switch direction {
        case .toGregorian: BikramSambatDate.monthName(month, style: settings.monthNames)
        case .toBikramSambat: String(GregorianDate.monthName(month).prefix(3))
        }
    }

    public mutating func setYear(_ year: Int, in dataset: CalendarDataset = .bundled) {
        self.year = year
        keepDayInMonth(dataset)
    }

    public mutating func setMonth(_ month: Int, in dataset: CalendarDataset = .bundled) {
        self.month = month
        keepDayInMonth(dataset)
    }

    public mutating func setDay(_ day: Int, in dataset: CalendarDataset = .bundled) {
        self.day = day
        keepDayInMonth(dataset)
    }

    /// Converts the other way, starting from the answer.
    public mutating func swap(in dataset: CalendarDataset = .bundled) {
        switch direction {
        case .toGregorian:
            guard let gregorian = GregorianDate(BikramSambatDate(year: year, month: month, day: day), in: dataset) else { return }
            direction = .toBikramSambat
            (year, month, day) = (gregorian.year, gregorian.month, gregorian.day)
        case .toBikramSambat:
            guard let bikramSambat = BikramSambatDate(GregorianDate(year: year, month: month, day: day), in: dataset) else { return }
            direction = .toGregorian
            (year, month, day) = (bikramSambat.year, bikramSambat.month, bikramSambat.day)
        }
    }

    /// The picked date in the other calendar, or nil outside the dataset.
    public func answer(today: GregorianDate, settings: DisplaySettings, dataset: CalendarDataset = .bundled) -> Answer? {
        let latin = DisplaySettings(digits: .latin, monthNames: .transliterated)
        let gregorian: GregorianDate
        let text: (DisplaySettings) -> String
        switch direction {
        case .toGregorian:
            guard let converted = GregorianDate(BikramSambatDate(year: year, month: month, day: day), in: dataset) else { return nil }
            gregorian = converted
            text = { converted.formatted(digits: $0.digits) }
        case .toBikramSambat:
            gregorian = GregorianDate(year: year, month: month, day: day)
            guard let converted = BikramSambatDate(gregorian, in: dataset) else { return nil }
            text = { converted.formatted($0) }
        }
        guard let weekday = gregorian.weekday, let start = today.noonUTC, let end = gregorian.noonUTC else { return nil }
        let days = Int((end.timeIntervalSince(start) / 86_400).rounded())
        let name = { (settings: DisplaySettings) in BikramSambatDate.shortWeekdayName(weekday, style: settings.monthNames) ?? "" }
        return Answer(
            text: "\(name(settings)), \(text(settings))",
            relative: WatchDayCopy.relative(days, digits: settings.digits),
            spoken: "\(name(latin)), \(text(latin)), \(WatchDayCopy.relative(days, digits: .latin))"
        )
    }

    private mutating func keepDayInMonth(_ dataset: CalendarDataset) {
        day = min(max(day, 1), dayCount(in: dataset))
    }
}
