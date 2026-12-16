// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore

/// A day's tithi, nakshatra and Kathmandu sun times, worded for display.
struct CalendarDayFacts: Hashable {
    let tithi: String
    let nakshatra: String
    let sunrise: String
    let sunset: String

    init?(_ date: BikramSambatDate, settings: DisplaySettings, dataset: CalendarDataset = AppData.dataset) {
        guard let day = DayPanchang(date, in: dataset) else { return nil }
        let style = settings.monthNames
        let time = { settings.digits.formatTime($0, in: .nepal, twentyFourHour: true, showsSeconds: false) }
        tithi = "\(day.lunarMonth.name(style: style)) \(day.tithi.fullName(style: style))"
        nakshatra = day.nakshatra.name(style: style)
        sunrise = time(day.sunrise)
        sunset = time(day.sunset)
    }
}
