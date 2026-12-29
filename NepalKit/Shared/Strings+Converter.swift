// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore

nonisolated extension Strings {
    static let converterWindowTitle = "Date Converter"
    static let convertTab = "Convert"
    static let dateMathTab = "Date Math"
    static let copyInEnglish = "Copy in English"
    static let copyInNepali = "Copy in Nepali"
    static let betweenLabel = "Between"
    static let addDaysLabel = "Add Days"
    static let ageLabel = "Age in BS"
    static let fromLabel = "From"
    static let toLabel = "To"
    static let bornLabel = "Born"
    static let onLabel = "On"
    static let daysLabel = "Days"
    static let dateMathFootnote = "Date math covers the supported range, 1975 to 2084 BS. NepalKit refuses dates outside it rather than guessing."
    static let dateMathOutOfRange = "That date is outside the supported range."
    static func dayCount(_ days: Int, digits: DigitScript) -> String {
        "\(digits.format(days)) \(abs(days) == 1 ? "day" : "days")"
    }
    static func weeksAndDays(weeks: Int, days: Int, digits: DigitScript) -> String {
        "\(digits.format(weeks)) \(weeks == 1 ? "week" : "weeks") and \(digits.format(days)) \(days == 1 ? "day" : "days")"
    }
    static func ageText(_ age: BikramSambatAge, digits: DigitScript) -> String {
        "\(digits.format(age.years)) years, \(digits.format(age.months)) months, \(digits.format(age.days)) days"
    }
    static func ageDetail(on date: String) -> String { "On \(date)" }
    static let typeAnyDateLabel = "Type any date"
    static let typeAnyDatePrompt = "Magh 1 2083, 15 Jan 2027, tomorrow"
    static let typeAnyDateHint = "Type a Nepali (BS) or English (AD) date."
    static let unreadableDate = "NepalKit can't read that as one date."
    static let bikramSambatLabel = "Bikram Sambat"
    static let swapDirectionLabel = "Swap Direction"
    static let copyBothLabel = "Copy Both"
    static func weekNumber(_ week: Int, digits: DigitScript) -> String { "Week \(digits.format(week))" }
}
