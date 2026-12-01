// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore

extension CalendarDataset {
    /// The supported range for messages, for example
    /// "1975–2084 BS (1918-04-13 to 2028-04-12 AD)".
    var rangeDescription: String {
        let years = "\(supportedRange.lowerBound)–\(supportedRange.upperBound) BS"
        guard let start = gregorianStart, let end = gregorianEnd else {
            return years
        }
        let startISO = ISODate.string(year: start.year, month: start.month, day: start.day)
        let endISO = ISODate.string(year: end.year, month: end.month, day: end.day)
        return "\(years) (\(startISO) to \(endISO) AD)"
    }
}
