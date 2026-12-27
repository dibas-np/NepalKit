// SPDX-License-Identifier: MIT
// Copyright (C) 2026 Dibas Sigdel
import Foundation

/// The digits numbers are written in.
public enum DigitScript: String, Sendable, Hashable, Codable, CaseIterable {
    /// 0123456789
    case latin
    /// ०१२३४५६७८९
    case devanagari
}

/// The language Bikram Sambat month names and weekday names are written in.
/// Gregorian month names are always English.
public enum MonthNameStyle: String, Sendable, Hashable, Codable, CaseIterable {
    /// Nepali names in Devanagari: बैशाख, आइत.
    case nepali
    /// Transliterated month names and English weekday names: Baisakh, Sunday.
    case transliterated
}

/// How dates are written: the digits and the month-name style, chosen
/// independently.
public struct DisplaySettings: Sendable, Hashable, Codable {
    public let digits: DigitScript
    public let monthNames: MonthNameStyle

    public init(digits: DigitScript, monthNames: MonthNameStyle) {
        self.digits = digits
        self.monthNames = monthNames
    }
}

private let devanagariDigits: [Character] = ["०", "१", "२", "३", "४", "५", "६", "७", "८", "९"]

extension DigitScript {
    /// A number written in this script: `DigitScript.devanagari.format(2083)`
    /// is "२०८३". A minus sign is kept.
    public func format(_ value: Int) -> String {
        render(latinDigits: String(value))
    }

    /// The clock time at `date` in `timeZone`, written in this script.
    ///
    /// The 12-hour form has no AM/PM marker: there is no established Nepali
    /// one to pair with Devanagari digits.
    public func formatTime(
        _ date: Date,
        in timeZone: TimeZone = .nepal,
        twentyFourHour: Bool = true,
        showsSeconds: Bool = true
    ) -> String {
        let calendar = ClockCalendars.gregorian(timeZone: timeZone)
        let hour24 = calendar.component(.hour, from: date)
        let hour = twentyFourHour ? twoDigits(hour24) : format(hour24 % 12 == 0 ? 12 : hour24 % 12)
        let minute = twoDigits(calendar.component(.minute, from: date))
        guard showsSeconds else { return "\(hour):\(minute)" }
        return "\(hour):\(minute):\(twoDigits(calendar.component(.second, from: date)))"
    }

    /// Renders a Latin-digit string in this script. Non-digits pass through.
    func render(latinDigits: String) -> String {
        switch self {
        case .latin:
            return latinDigits
        case .devanagari:
            return String(latinDigits.map { character in
                guard character.isASCII,
                      let value = character.wholeNumberValue,
                      devanagariDigits.indices.contains(value)
                else { return character }
                return devanagariDigits[value]
            })
        }
    }

    private func twoDigits(_ value: Int) -> String {
        render(latinDigits: value < 10 ? "0\(value)" : String(value))
    }
}

private let transliteratedMonthNames = [
    "Baisakh", "Jestha", "Ashar", "Shrawan", "Bhadra", "Ashoj",
    "Kartik", "Mangsir", "Poush", "Magh", "Falgun", "Chaitra",
]

private let nepaliMonthNames = [
    "बैशाख", "जेठ", "असार", "साउन", "भदौ", "असोज",
    "कात्तिक", "मंसिर", "पुस", "माघ", "फागुन", "चैत",
]

private let otherMonthSpellings = [
    ["baishakh", "baishak", "baisak", "vaishakh", "vaisakh", "vaishakha", "बैसाख", "वैशाख"],
    ["jeth", "jesth", "jyeshtha", "jyestha", "ज्येष्ठ", "जेष्ठ"],
    ["asar", "asadh", "ashad", "ashadh", "ashadha", "आषाढ", "आषाढ़"],
    ["saun", "sawan", "shravan", "shravana", "srawan", "श्रावण"],
    ["bhadau", "bhado", "bhadrapad", "bhadrapada", "भाद्र", "भाद्रपद"],
    ["asoj", "ashwin", "ashwina", "ashvin", "aswin", "आश्विन", "अश्विन"],
    ["kattik", "kartika", "कार्तिक"],
    ["mansir", "manshir", "mangshir", "margashirsha", "मङ्सिर", "मार्ग", "मार्गशीर्ष"],
    ["push", "paush", "pausha", "pus", "पुष", "पौष"],
    ["maagh", "magha"],
    ["fagun", "phagun", "phalgun", "phalguna", "फाल्गुन", "फाल्गुण"],
    ["chait", "चैत्र"],
]

private let nepaliWeekdayNames = [
    "आइत", "सोम", "मंगल", "बुध", "बिही", "शुक्र", "शनि",
]

private let nepaliLongWeekdayNames = [
    "आइतबार", "सोमबार", "मंगलबार", "बुधबार", "बिहीबार", "शुक्रबार", "शनिबार",
]

private let englishWeekdayNames = [
    "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday",
]

private let gregorianMonthNames = [
    "January", "February", "March", "April", "May", "June",
    "July", "August", "September", "October", "November", "December",
]

extension BikramSambatDate {
    /// The twelve month names, Baisakh through Chaitra.
    public static func monthNames(style: MonthNameStyle) -> [String] {
        switch style {
        case .nepali: nepaliMonthNames
        case .transliterated: transliteratedMonthNames
        }
    }

    /// Other common spellings of each month name, in lower case, Baisakh
    /// through Chaitra. They are for reading input, not for display.
    public static let monthSpellings = otherMonthSpellings

    /// The name of month 1 (Baisakh) through 12 (Chaitra). A month outside
    /// 1–12 is returned as its number rather than trapping.
    public static func monthName(_ month: Int, style: MonthNameStyle) -> String {
        let names = monthNames(style: style)
        guard (1 ... names.count).contains(month) else { return String(month) }
        return names[month - 1]
    }

    /// The seven weekday names, Sunday through Saturday.
    public static func weekdayNames(style: MonthNameStyle) -> [String] {
        switch style {
        case .nepali: nepaliWeekdayNames
        case .transliterated: englishWeekdayNames
        }
    }

    /// The name of weekday 1 (Sunday) through 7 (Saturday), or nil outside 1–7.
    public static func weekdayName(_ weekday: Int, style: MonthNameStyle) -> String? {
        guard (1 ... 7).contains(weekday) else { return nil }
        return weekdayNames(style: style)[weekday - 1]
    }

    /// A full weekday name ("Monday", "सोमबार"), or nil outside 1–7.
    public static func longWeekdayName(_ weekday: Int, style: MonthNameStyle) -> String? {
        guard (1 ... 7).contains(weekday) else { return nil }
        return (style == .nepali ? nepaliLongWeekdayNames : englishWeekdayNames)[weekday - 1]
    }

    /// A short weekday name ("Mon"), or nil outside 1–7.
    public static func shortWeekdayName(_ weekday: Int, style: MonthNameStyle) -> String? {
        guard let name = weekdayName(weekday, style: style) else { return nil }
        switch style {
        case .nepali: return name
        case .transliterated: return String(name.prefix(3))
        }
    }

    /// The date as "day month year", or "day month" without the year:
    /// "11 Ashoj 2083", "११ असोज २०८३".
    public func formatted(_ settings: DisplaySettings, includesYear: Bool = true) -> String {
        let dayAndMonth = "\(settings.digits.format(day)) \(Self.monthName(month, style: settings.monthNames))"
        guard includesYear else { return dayAndMonth }
        return "\(dayAndMonth) \(settings.digits.format(year))"
    }
}

extension GregorianDate {
    /// The twelve English month names, January through December.
    public static let monthNames = gregorianMonthNames

    /// The English name of month 1 (January) through 12 (December). A month
    /// outside 1–12 is returned as its number rather than trapping.
    public static func monthName(_ month: Int) -> String {
        guard (1 ... monthNames.count).contains(month) else { return String(month) }
        return monthNames[month - 1]
    }

    /// The date as "day month year" with an English month name and digits in
    /// `digits`: "27 September 2026", "२७ September २०२६".
    public func formatted(digits: DigitScript) -> String {
        "\(digits.format(day)) \(Self.monthName(month)) \(digits.format(year))"
    }
}

enum ClockCalendars {
    private static let lock = NSLock()
    private nonisolated(unsafe) static var calendars: [String: Calendar] = [:]

    static func gregorian(timeZone: TimeZone) -> Calendar {
        lock.lock()
        defer { lock.unlock() }
        if let cached = calendars[timeZone.identifier] { return cached }
        var calendar = Calendar(identifier: .gregorian)
        // A fixed zone: an autoupdating one would drift from its cache key.
        calendar.timeZone = TimeZone(identifier: timeZone.identifier) ?? timeZone
        calendars[timeZone.identifier] = calendar
        return calendar
    }
}
