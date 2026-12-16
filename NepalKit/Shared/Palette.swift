// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import SwiftUI

/// NepalKit uses the system's colours, so they follow Dark Mode, Increase Contrast
/// and the accent colour the user picks.
extension ShapeStyle where Self == Color {
    /// Today's marker and the date card.
    static var today: Color { .red }

    /// Saturdays and public holidays.
    static var holiday: Color { .red }
}
