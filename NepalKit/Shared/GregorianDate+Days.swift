// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore

extension GregorianDate {
    /// Whole days from this date to `other`, negative when `other` is earlier.
    func days(until other: GregorianDate) -> Int? {
        guard let start = noonUTC, let end = other.noonUTC else { return nil }
        return Int((end.timeIntervalSince(start) / 86_400).rounded())
    }
}
