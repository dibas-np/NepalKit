// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import SwiftUI

enum ObservanceKind: Hashable {
    case monthStart
    case festival
    case publicHoliday
    case personalEvent
    case appleCalendar(Color)

    var color: Color {
        switch self {
        case .monthStart: .indigo
        case .festival: .orange
        case .publicHoliday: .red
        case .personalEvent: .purple
        case .appleCalendar(let color): color
        }
    }

    func tint(for scheme: ColorScheme) -> Color {
        scheme == .dark ? .againstWhite(color) : color
    }
}
