// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel

/// The Bikram Sambat half of a `ConversionResult`.
public struct BikramSambatPart: Codable, Equatable, Sendable {
    public let date: String
    public let year: Int
    public let month: Int
    public let day: Int
    public let monthName: String
    public let monthNameNepali: String
    public let formatted: String
    public let formattedNepali: String

    enum CodingKeys: String, CodingKey {
        case date, year, month, day, formatted
        case monthName = "month_name"
        case monthNameNepali = "month_name_nepali"
        case formattedNepali = "formatted_nepali"
    }
}
