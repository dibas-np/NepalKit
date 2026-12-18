// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation

enum TimeZoneSearch {
    static let limit = 50

    static func matches(_ text: String) -> [String] {
        let query = text.trimmingCharacters(in: .whitespaces)
        let zones = TimeZone.knownTimeZoneIdentifiers.filter { $0.contains("/") }
        guard !query.isEmpty else { return Array(zones.prefix(limit)) }
        return Array(zones.filter { label(for: $0).localizedStandardContains(query) }.prefix(limit))
    }

    static func label(for identifier: String) -> String {
        let parts = identifier.split(separator: "/").map { String($0).replacing("_", with: " ") }
        return parts.reversed().joined(separator: ", ")
    }
}
