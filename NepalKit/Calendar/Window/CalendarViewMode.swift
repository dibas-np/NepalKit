// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel

/// How much of the calendar the window shows at once.
enum CalendarViewMode: String, CaseIterable, Identifiable {
    case day
    case week
    case month
    case year

    var id: Self { self }

    var title: String {
        switch self {
        case .day: Strings.dayViewLabel
        case .week: Strings.weekViewLabel
        case .month: Strings.monthViewLabel
        case .year: Strings.yearViewLabel
        }
    }
}
