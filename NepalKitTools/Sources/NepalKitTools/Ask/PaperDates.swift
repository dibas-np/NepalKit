// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore

/// A date read from an invitation or a patro, and what it's for.
public struct PaperDate: Equatable, Sendable {
    public let title: String
    public let date: AskDate
    /// The line the date was read from, to show beside it.
    public let line: String
}

/// Finds the dates in text read from paper, a line at a time, without a model.
public enum PaperDates {
    /// Each date in `lines`, titled by the rest of its line, or else by the
    /// nearest line above it with no date.
    public static func find(in lines: [String]) -> [PaperDate] {
        var found: [PaperDate] = []
        var heading = ""
        for line in lines {
            let text = line.trimmingCharacters(in: .whitespacesAndNewlines)
            guard let reading = AskParser.date(AskParser.words(text)) else {
                if !text.isEmpty { heading = text }
                continue
            }
            let rest = remainder(of: text, without: reading)
            let paper = PaperDate(title: rest.count > 2 ? rest : heading, date: reading.value, line: text)
            if !found.contains(paper) { found.append(paper) }
        }
        return found
    }

    /// The line's own words with the date and its trimmings taken out, in the line's spelling.
    private static func remainder(of line: String, without reading: AskParser.Reading<AskDate>) -> String {
        let words = AskParser.words(line)
        let dateWords = Set(reading.used.map { words[$0] })
        return line.split(whereSeparator: \.isWhitespace).filter { token in
            let parts = AskParser.words(String(token))
            return !parts.isEmpty && !parts.allSatisfy { dateWords.contains($0) || noise.contains($0) || Int($0) != nil }
        }
        .joined(separator: " ")
        .trimmingCharacters(in: .punctuationCharacters.union(.whitespaces))
    }

    /// Words around a printed date: "साल", "गते", weekdays, filler.
    private static let noise: Set<String> = {
        var words = AskVocabulary.filler.union(AskVocabulary.suffixes).union(["साल", "गते", "मिति", "बार", "date", "dated"])
        for style in MonthNameStyle.allCases {
            for weekday in 1 ... 7 {
                if let name = BikramSambatDate.weekdayName(weekday, style: style)?.lowercased() {
                    words.insert(name)
                    words.insert(name + "बार")
                }
            }
        }
        return words
    }()
}
