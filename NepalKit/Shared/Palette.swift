// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import SwiftUI

extension ShapeStyle where Self == Color {
    /// NepalKit's one accent: today, holidays and festivals as fills. The rest is neutral.
    static var crimson: Color { Color("Crimson") }

    /// Saturdays and public holidays. Lighter in Dark Mode, for 4.5:1 on dark glass.
    static var holiday: Color { Color("Holiday") }
}
