// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore

/// A day's Panchanga at Kathmandu sunrise, computed from the Sun and Moon.
public struct TithiFacts: Codable, Hashable, Sendable {
    public let day: DayFacts
    /// "Shukla Saptami".
    public let tithi: String
    /// "शुक्ल सप्तमी".
    public let tithiNepali: String
    /// 1 through 30, new moon to new moon.
    public let tithiNumber: Int
    /// "Poush", with "Adhik" before an adhik month.
    public let lunarMonth: String
    public let lunarMonthNepali: String
    public let nakshatra: String
    public let nakshatraNepali: String
    public let sunrise: Date
    public let sunset: Date
    public let tithiEnds: Date

    init(_ panchang: DayPanchang, day: DayFacts) {
        self.day = day
        tithi = panchang.tithi.fullName(style: .transliterated)
        tithiNepali = panchang.tithi.fullName(style: .nepali)
        tithiNumber = panchang.tithi.number
        lunarMonth = panchang.lunarMonth.name(style: .transliterated)
        lunarMonthNepali = panchang.lunarMonth.name(style: .nepali)
        nakshatra = panchang.nakshatra.name(style: .transliterated)
        nakshatraNepali = panchang.nakshatra.name(style: .nepali)
        sunrise = panchang.sunrise
        sunset = panchang.sunset
        tithiEnds = panchang.tithiEnds
    }
}
