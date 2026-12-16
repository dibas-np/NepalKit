// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore

/// Everything NepalKit knows about one day, in both calendars and both scripts.
public struct DayFacts: Codable, Hashable, Sendable {
    public struct Observance: Codable, Hashable, Sendable {
        public let english: String
        public let nepali: String
    }

    public let bikramSambat: DayInput
    public let gregorian: DayInput
    /// "1 Poush 2083".
    public let bikramSambatText: String
    /// "१ पुस २०८३".
    public let bikramSambatNepali: String
    /// "16 December 2026".
    public let gregorianText: String
    /// "Wednesday".
    public let weekday: String
    /// "बुधबार".
    public let weekdayNepali: String
    public let observances: [Observance]
    public let isPublicHoliday: Bool
    /// Days from today: 0 today, negative in the past.
    public let daysFromToday: Int?
    /// The year's month lengths are a projection, not yet published.
    public let isProvisional: Bool

    /// Nil outside the dataset.
    public init?(
        _ date: BikramSambatDate, today: GregorianDate?, dataset: CalendarDataset = .bundled,
        festivals: FestivalCalendar = .panchanga, holidays: PublicHolidayCalendar = .gazette
    ) {
        guard let gregorian = GregorianDate(date, in: dataset), let weekday = gregorian.weekday else { return nil }
        bikramSambat = DayInput(date)
        self.gregorian = DayInput(gregorian)
        bikramSambatText = date.formatted(DisplaySettings(digits: .latin, monthNames: .transliterated))
        bikramSambatNepali = date.formatted(DisplaySettings(digits: .devanagari, monthNames: .nepali))
        gregorianText = gregorian.formatted(digits: .latin)
        self.weekday = BikramSambatDate.weekdayName(weekday, style: .transliterated) ?? ""
        weekdayNepali = BikramSambatDate.weekdayName(weekday, style: .nepali) ?? ""
        observances = holidays.observances(on: date, festivals: festivals).map { Observance(english: $0.english, nepali: $0.nepali) }
        isPublicHoliday = holidays.isNationwideHoliday(date)
        daysFromToday = today.flatMap { $0.noonUTC }.flatMap { start in
            gregorian.noonUTC.map { Int(($0.timeIntervalSince(start) / 86_400).rounded()) }
        }
        isProvisional = dataset.isProvisional(date.year)
    }
}
