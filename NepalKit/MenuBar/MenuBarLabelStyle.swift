// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel

/// How much the menu bar label says.
nonisolated enum MenuBarLabelStyle: String, CaseIterable, Sendable, Hashable {
    /// The day and month, with the optional weekday, year and time.
    case date
    /// The day of the month and the time.
    case dayAndTime
    /// The day and month as numbers, and the time.
    case compact
    /// The day of the month alone.
    case dayOnly

    /// Whether this style shows the time without the separate time setting.
    var includesTime: Bool { self == .dayAndTime || self == .compact }
}
