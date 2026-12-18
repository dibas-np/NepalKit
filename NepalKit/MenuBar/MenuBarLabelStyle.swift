// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel

nonisolated enum MenuBarLabelStyle: String, CaseIterable, Sendable, Hashable {
    case date
    case dayAndTime
    case compact
    case dayOnly

    var includesTime: Bool { self == .dayAndTime || self == .compact }
}
