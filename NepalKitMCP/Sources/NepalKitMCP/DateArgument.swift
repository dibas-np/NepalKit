// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation

/// A tool's `date` argument, read as year, month and day without checking
/// them against any calendar.
struct DateArgument: Equatable {
    let year: Int
    let month: Int
    let day: Int

    /// Accepts `YYYY-MM-DD`, also with `/` or `.` between the parts.
    init(_ raw: String?) throws(ToolError) {
        let text = raw?.trimmingCharacters(in: .whitespaces) ?? ""
        guard !text.isEmpty else {
            throw ToolError(message: "Missing 'date'. Pass it as YYYY-MM-DD.")
        }
        let parts = text.split { $0 == "-" || $0 == "/" || $0 == "." }
        guard parts.count == 3,
              let year = Int(parts[0]),
              let month = Int(parts[1]),
              let day = Int(parts[2])
        else {
            throw ToolError(message: "Couldn't read '\(text)'. Pass the date as YYYY-MM-DD, for example 2083-01-01.")
        }
        self.year = year
        self.month = month
        self.day = day
    }

    var iso: String {
        ISODate.string(year: year, month: month, day: day)
    }
}
