// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore

extension AskParser {
    /// A date written with a month name, or as numbers like 2083-09-15.
    static func date(_ words: [String]) -> AskDate? {
        if let numeric = words.lazy.compactMap({ numericDate($0, words: words) }).first { return numeric }
        let numbers = words.compactMap { Int($0) }
        guard let day = numbers.first(where: { (1 ... 32).contains($0) }) else { return nil }
        let year = numbers.first { $0 >= 1000 }
        if let month = words.lazy.compactMap({ AskVocabulary.bikramSambatMonths[$0] }).first {
            return AskDate(.bikramSambat, year: year, month: month, day: day)
        }
        if let month = words.lazy.compactMap({ AskVocabulary.gregorianMonths[$0] }).first {
            return AskDate(.gregorian, year: year, month: month, day: day)
        }
        return nil
    }

    /// "2083-09-15", "15/1/2027", "1/15/2027". A year NepalKit's Gregorian
    /// data can't reach (2029 on) is Bikram Sambat; BS or AD in the question
    /// decides the rest, and Gregorian is the default.
    private static func numericDate(_ word: String, words: [String]) -> AskDate? {
        let parts = word.split(whereSeparator: { $0 == "-" || $0 == "/" }).compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        // Year, month, day.
        let ordered: [Int]
        if parts[0] >= 1000 {
            ordered = parts
        } else if parts[2] >= 1000 {
            ordered = parts[1] > 12 ? [parts[2], parts[0], parts[1]] : [parts[2], parts[1], parts[0]]
        } else {
            return nil
        }
        let year = ordered[0], month = ordered[1], day = ordered[2]
        let saysBS = words.contains(where: AskVocabulary.bikramSambatMarks.contains)
        let saysAD = words.contains(where: AskVocabulary.gregorianMarks.contains)
        let calendar: CalendarKind = saysBS || (year >= 2029 && !saysAD) ? .bikramSambat : .gregorian
        return AskDate(calendar, year: year, month: month, day: day)
    }

    /// Days from today: "tomorrow", "in 10 days", "३ दिन अघि", "2 weeks later".
    static func offset(_ words: [String]) -> Int? {
        if let relative = words.lazy.compactMap({ AskVocabulary.relativeDays[$0] }).first { return relative }
        for (index, word) in words.enumerated() {
            guard let unit = AskVocabulary.dayUnits[word], index > 0, let count = Int(words[index - 1]) else { continue }
            let before = words[..<(index - 1)], after = words[(index + 1)...]
            if after.contains(where: AskVocabulary.backward.contains) { return -count * unit }
            if after.contains(where: AskVocabulary.forward.contains) || before.contains(where: AskVocabulary.forward.contains) {
                return count * unit
            }
        }
        return nil
    }
}
