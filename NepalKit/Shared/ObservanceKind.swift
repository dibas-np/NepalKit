// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import SwiftUI

/// What makes a day worth marking. Each kind has a system colour, as each of
/// Apple Calendar's calendars does.
enum ObservanceKind: Hashable {
    case monthStart
    case festival
    case publicHoliday

    var color: Color {
        switch self {
        case .monthStart: .indigo
        case .festival: .orange
        case .publicHoliday: .red
        }
    }
}
