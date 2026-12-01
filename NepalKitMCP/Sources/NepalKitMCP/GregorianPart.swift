// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel

/// The Gregorian half of a `ConversionResult`.
public struct GregorianPart: Codable, Equatable, Sendable {
    public let date: String
    public let year: Int
    public let month: Int
    public let day: Int
    public let formatted: String
}
