// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
enum PopoverDestination: String, CaseIterable {
    case today
    case month
    case convert
    case clocks

    var title: String {
        switch self {
        case .today: Strings.todayLabel
        case .month: Strings.monthLabel
        case .convert: Strings.converterLabel
        case .clocks: Strings.clocksLabel
        }
    }
}
