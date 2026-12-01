// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel

/// One day in both calendars, as a tool returns it. Optional fields are left
/// out of the JSON when nil.
public struct ConversionResult: Codable, Equatable, Sendable {
    public let bs: BikramSambatPart
    public let ad: GregorianPart
    public let weekday: String?
    public let weekdayNepali: String?
    public let provisional: Bool?
    public let note: String?
    public let festivals: [String]?
    public let publicHolidays: [HolidayPart]?
    public var timeZone: String?

    enum CodingKeys: String, CodingKey {
        case bs, ad, weekday, provisional, note, festivals
        case weekdayNepali = "weekday_nepali"
        case publicHolidays = "public_holidays"
        case timeZone = "time_zone"
    }
}
