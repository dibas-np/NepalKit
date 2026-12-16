// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import SwiftUI

/// What makes a day worth marking. Each kind has a system colour, as each of
/// Apple Calendar's calendars does.
enum ObservanceKind: Hashable {
    case monthStart
    case festival
    case publicHoliday
    /// A date the person saved in NepalKit, such as a tithi birthday.
    case personalEvent
    /// An Apple Calendar event, in its calendar's colour.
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

    /// The tint behind a chip's primary text. In Dark Mode that text is white, so
    /// the colour is darkened as far as white text needs.
    func tint(for scheme: ColorScheme) -> Color {
        scheme == .dark ? .againstWhite(color) : color
    }
}
