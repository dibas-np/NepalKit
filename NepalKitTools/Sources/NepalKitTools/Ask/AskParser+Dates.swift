// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore

extension AskParser {
    /// A date written with a month name, or as numbers like 2083-09-15. The
    /// day is the number beside the month name, with nothing but filler
    /// between, so "6 PM, 15 Magh" is the 15th and "you may bring 2 guests"
    /// is no date.
    static func date(_ words: [String]) -> Reading<AskDate>? {
        let marks = indices(words, AskVocabulary.bikramSambatMarks).union(indices(words, AskVocabulary.gregorianMarks))
        for index in words.indices {
            if let numeric = numericDate(words[index], words: words) { return Reading(value: numeric, used: marks.union([index])) }
        }
        let named = words.indices.lazy.compactMap { index in
            AskVocabulary.bikramSambatMonths[words[index]].map { NamedMonth(index: index, calendar: .bikramSambat, month: $0) }
        }.first ?? words.indices.lazy.compactMap { index in
            AskVocabulary.gregorianMonths[words[index]].map { NamedMonth(index: index, calendar: .gregorian, month: $0) }
        }.first
        guard let named, let day = dayBeside(named.index, in: words), let dayValue = Int(words[day]) else { return nil }
        let year = words.indices.first { $0 != day && Int(words[$0]).map { $0 >= 1000 } ?? false }
        let used = marks.union([day, named.index]).union(year.map { [$0] } ?? [])
        return Reading(value: AskDate(named.calendar, year: year.flatMap { Int(words[$0]) }, month: named.month, day: dayValue), used: used)
    }

    /// A month name in the question, and where it is.
    private struct NamedMonth {
        let index: Int
        let calendar: CalendarKind
        let month: Int
    }

    /// The nearest number from 1 to 32 to the month name at `month`, with only filler between.
    private static func dayBeside(_ month: Int, in words: [String]) -> Int? {
        words.indices
            .filter { index in
                guard let number = Int(words[index]), (1 ... 32).contains(number) else { return false }
                let between = index < month ? words[(index + 1) ..< month] : words[(month + 1) ..< index]
                return between.allSatisfy(AskVocabulary.filler.contains)
            }
            .min { abs($0 - month) < abs($1 - month) }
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
    static func offset(_ words: [String]) -> Reading<Int>? {
        if let index = words.indices.first(where: { AskVocabulary.relativeDays[words[$0]] != nil }),
           let days = AskVocabulary.relativeDays[words[index]] {
            return Reading(value: days, used: [index])
        }
        for (index, word) in words.enumerated() {
            guard let unit = AskVocabulary.dayUnits[word], index > 0, let count = Int(words[index - 1]) else { continue }
            let used: Set = [index - 1, index]
            if let back = words.indices.first(where: { $0 > index && AskVocabulary.backward.contains(words[$0]) }) {
                return Reading(value: -count * unit, used: used.union([back]))
            }
            if let ahead = words.indices.first(where: { $0 != index - 1 && $0 != index && AskVocabulary.forward.contains(words[$0]) }) {
                return Reading(value: count * unit, used: used.union([ahead]))
            }
        }
        return nil
    }
}
