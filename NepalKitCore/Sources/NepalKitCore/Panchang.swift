// SPDX-License-Identifier: MIT
// Copyright (C) 2026 Dibas Sigdel
import Foundation

/// The waxing or waning half of a lunar month.
public enum Paksha: String, Hashable, Sendable, Codable, CaseIterable {
    case shukla
    case krishna

    public func name(style: MonthNameStyle) -> String {
        switch (self, style) {
        case (.shukla, .nepali): "शुक्ल"
        case (.shukla, .transliterated): "Shukla"
        case (.krishna, .nepali): "कृष्ण"
        case (.krishna, .transliterated): "Krishna"
        }
    }
}

/// A lunar day: the time the Moon takes to gain 12° on the Sun.
///
/// Numbered 1 through 30 from new moon: 1–15 are the Shukla paksha, ending
/// at Purnima (15), and 16–30 the Krishna paksha, ending at Aunsi (30).
public struct Tithi: Hashable, Sendable, Codable {
    public let number: Int

    /// Nil unless `number` is 1 through 30.
    public init?(number: Int) {
        guard (1 ... 30).contains(number) else { return nil }
        self.number = number
    }

    public init?(paksha: Paksha, day: Int) {
        guard (1 ... 15).contains(day) else { return nil }
        self.number = paksha == .shukla ? day : day + 15
    }

    public var paksha: Paksha { number <= 15 ? .shukla : .krishna }

    /// 1 through 15 within the paksha.
    public var day: Int { (number - 1) % 15 + 1 }

    /// The tithi's own name, such as "सप्तमी" or "Purnima".
    public func name(style: MonthNameStyle) -> String {
        let names = style == .nepali ? nepaliTithiNames : transliteratedTithiNames
        return number == 30 ? names[15] : names[day - 1]
    }

    /// The name with its paksha, such as "शुक्ल सप्तमी". Purnima and Aunsi
    /// name their paksha already and stand alone.
    public func fullName(style: MonthNameStyle) -> String {
        day == 15 ? name(style: style) : "\(paksha.name(style: style)) \(name(style: style))"
    }

    private enum CodingKeys: String, CodingKey { case number }

    public init(from decoder: any Decoder) throws {
        let number = try decoder.container(keyedBy: CodingKeys.self).decode(Int.self, forKey: .number)
        guard let tithi = Tithi(number: number) else {
            throw DecodingError.dataCorrupted(.init(
                codingPath: decoder.codingPath, debugDescription: "A tithi is numbered 1 through 30, not \(number)."
            ))
        }
        self = tithi
    }
}

/// One of the 27 lunar mansions, numbered from Ashwini.
public struct Nakshatra: Hashable, Sendable, Codable {
    public let number: Int

    public init?(number: Int) {
        guard (1 ... 27).contains(number) else { return nil }
        self.number = number
    }

    public func name(style: MonthNameStyle) -> String {
        (style == .nepali ? nepaliNakshatraNames : transliteratedNakshatraNames)[number - 1]
    }

    private enum CodingKeys: String, CodingKey { case number }

    public init(from decoder: any Decoder) throws {
        let number = try decoder.container(keyedBy: CodingKeys.self).decode(Int.self, forKey: .number)
        guard let nakshatra = Nakshatra(number: number) else {
            throw DecodingError.dataCorrupted(.init(
                codingPath: decoder.codingPath, debugDescription: "A nakshatra is numbered 1 through 27, not \(number)."
            ))
        }
        self = nakshatra
    }
}

/// A lunar month, named in the purnimanta reckoning Nepal's Panchanga uses:
/// the month ends at full moon, so a Krishna paksha belongs to the month
/// that follows the Shukla paksha before it.
public struct LunarMonth: Hashable, Sendable, Codable {
    /// 1 (Baisakh) through 12 (Chaitra), named like the Bikram Sambat months.
    public let month: Int
    /// An intercalary (adhik) month, which repeats the name of the month after it.
    public let isAdhik: Bool

    public init(month: Int, isAdhik: Bool = false) {
        self.month = month
        self.isAdhik = isAdhik
    }

    public func name(style: MonthNameStyle) -> String {
        let name = BikramSambatDate.monthName(month, style: style)
        guard isAdhik else { return name }
        return style == .nepali ? "अधिक \(name)" : "Adhik \(name)"
    }
}

/// The almanac of one Bikram Sambat day at Kathmandu, computed from the
/// positions of the Sun and the Moon.
///
/// The tithi, nakshatra and lunar month are those in force at sunrise, as a
/// Panchanga prints them. The civil date itself still changes at midnight.
public struct DayPanchang: Hashable, Sendable {
    public let date: BikramSambatDate
    public let sunrise: Date
    public let sunset: Date
    public let tithi: Tithi
    /// When the sunrise tithi ends, which may be after the next sunrise.
    public let tithiEnds: Date
    public let nakshatra: Nakshatra
    public let lunarMonth: LunarMonth
    /// The lit fraction of the Moon's disc at sunrise, 0 (new) through 1 (full).
    public let moonIllumination: Double

    /// Nil if the date does not exist or is outside the dataset's range.
    public init?(_ date: BikramSambatDate, in dataset: CalendarDataset = .bundled) {
        guard let gregorian = GregorianDate(date, in: dataset), let noonUTC = gregorian.noonUTC,
              let sun = Astronomy.sunriseAndSunset(
                  nearJulianDay: Astronomy.julianDay(noonUTC) - Double(TimeZone.nepal.secondsFromGMT()) / 86400
              ),
              let tithi = Tithi(number: Int(Astronomy.elongation(julianDayUT: sun.rise) / 12) + 1),
              let nakshatra = Nakshatra(number: Int(Astronomy.siderealMoonLongitude(julianDayUT: sun.rise) / (360 / 27)) + 1)
        else { return nil }
        self.date = date
        sunrise = Astronomy.date(julianDay: sun.rise)
        sunset = Astronomy.date(julianDay: sun.set)
        self.tithi = tithi
        tithiEnds = Astronomy.date(julianDay: Astronomy.nextElongation(Double(tithi.number % 30) * 12, after: sun.rise))
        self.nakshatra = nakshatra
        lunarMonth = Self.lunarMonth(at: sun.rise, paksha: tithi.paksha)
        moonIllumination = (1 - cos(Astronomy.radians(Astronomy.elongation(julianDayUT: sun.rise)))) / 2
    }

    /// The purnimanta month of the instant `jd`.
    ///
    /// The Krishna paksha takes the name of the amanta month that follows,
    /// but an adhik month is always reckoned new moon to new moon: the
    /// Krishna paksha before it belongs to the regular month of the same
    /// name, and its own Krishna paksha stays adhik.
    static func lunarMonth(at jd: Double, paksha: Paksha) -> LunarMonth {
        let current = amantaMonth(opening: Astronomy.previousElongation(0, before: jd))
        guard paksha == .krishna, !current.isAdhik else { return current }
        let next = amantaMonth(opening: Astronomy.nextElongation(0, after: jd))
        return LunarMonth(month: next.month)
    }

    /// An amanta month is named for the solar month its opening new moon
    /// falls in, and is adhik when the next new moon falls in the same one.
    private static func amantaMonth(opening: Double) -> LunarMonth {
        let closing = Astronomy.nextElongation(0, after: opening + 1)
        let sign = Int(Astronomy.siderealSunLongitude(julianDayUT: opening) / 30)
        let nextSign = Int(Astronomy.siderealSunLongitude(julianDayUT: closing) / 30)
        return LunarMonth(month: sign + 1, isAdhik: sign == nextSign)
    }
}

private let nepaliTithiNames = [
    "प्रतिपदा", "द्वितीया", "तृतीया", "चतुर्थी", "पञ्चमी", "षष्ठी", "सप्तमी", "अष्टमी",
    "नवमी", "दशमी", "एकादशी", "द्वादशी", "त्रयोदशी", "चतुर्दशी", "पूर्णिमा", "औंसी",
]

private let transliteratedTithiNames = [
    "Pratipada", "Dwitiya", "Tritiya", "Chaturthi", "Panchami", "Shashthi", "Saptami", "Ashtami",
    "Navami", "Dashami", "Ekadashi", "Dwadashi", "Trayodashi", "Chaturdashi", "Purnima", "Aunsi",
]

private let nepaliNakshatraNames = [
    "अश्विनी", "भरणी", "कृत्तिका", "रोहिणी", "मृगशिरा", "आर्द्रा", "पुनर्वसु", "पुष्य", "आश्लेषा",
    "मघा", "पूर्वफाल्गुनी", "उत्तरफाल्गुनी", "हस्त", "चित्रा", "स्वाती", "विशाखा", "अनुराधा", "ज्येष्ठा",
    "मूल", "पूर्वाषाढा", "उत्तराषाढा", "श्रवण", "धनिष्ठा", "शतभिषा", "पूर्वभाद्रपद", "उत्तरभाद्रपद", "रेवती",
]

private let transliteratedNakshatraNames = [
    "Ashwini", "Bharani", "Krittika", "Rohini", "Mrigashira", "Ardra", "Punarvasu", "Pushya", "Ashlesha",
    "Magha", "Purva Phalguni", "Uttara Phalguni", "Hasta", "Chitra", "Swati", "Vishakha", "Anuradha", "Jyeshtha",
    "Mula", "Purva Ashadha", "Uttara Ashadha", "Shravana", "Dhanishta", "Shatabhisha", "Purva Bhadrapada",
    "Uttara Bhadrapada", "Revati",
]
