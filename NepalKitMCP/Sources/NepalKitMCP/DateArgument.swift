// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation

struct DateArgument: Equatable {
    private static let separators: Set<Character> = ["-", "/", "."]

    let year: Int
    let month: Int
    let day: Int

    init(_ raw: String?, name: String = "date") throws(ToolError) {
        let text = raw?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !text.isEmpty else {
            throw ToolError(message: "Missing '\(name)'. Pass it as YYYY-MM-DD.")
        }
        let used = text.filter(Self.separators.contains)
        let parts = text.split(omittingEmptySubsequences: false, whereSeparator: Self.separators.contains)
        guard used.count == 2,
              Set(used).count == 1,
              parts.count == 3,
              parts.allSatisfy({ !$0.isEmpty && $0.allSatisfy { $0.isASCII && $0.isNumber } }),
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
