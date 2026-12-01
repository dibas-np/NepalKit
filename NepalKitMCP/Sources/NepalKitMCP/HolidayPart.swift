// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel

/// A public holiday on a `ConversionResult`'s day.
public struct HolidayPart: Codable, Equatable, Sendable {
    public let nameNepali: String
    public let name: String?
    public let scope: String

    enum CodingKeys: String, CodingKey {
        case name, scope
        case nameNepali = "name_nepali"
    }
}
