// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore

/// The SF Symbols moon phase for a tithi: new moon at Aunsi, full at Purnima.
nonisolated enum MoonPhaseGlyph {
    static func symbol(for tithi: Tithi) -> Symbols {
        switch tithi.number {
        case 30, 1: Symbols.newMoon
        case 2 ... 6: Symbols.waxingCrescent
        case 7 ... 8: Symbols.firstQuarter
        case 9 ... 13: Symbols.waxingGibbous
        case 14 ... 16: Symbols.fullMoon
        case 17 ... 21: Symbols.waningGibbous
        case 22 ... 23: Symbols.lastQuarter
        default: Symbols.waningCrescent
        }
    }
}
