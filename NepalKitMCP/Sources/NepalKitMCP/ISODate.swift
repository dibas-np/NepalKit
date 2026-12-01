// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation

/// `YYYY-MM-DD` text, with Latin digits whatever the user's locale.
enum ISODate {
    private static let locale = Locale(identifier: "en_US_POSIX")

    static func string(year: Int, month: Int, day: Int) -> String {
        "\(padded(year, to: 4))-\(padded(month, to: 2))-\(padded(day, to: 2))"
    }

    private static func padded(_ value: Int, to length: Int) -> String {
        value.formatted(.number.grouping(.never).precision(.integerLength(length...)).locale(locale))
    }
}
