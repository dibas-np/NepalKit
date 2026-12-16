// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore

/// Reads a question in English, Nepali or romanised Nepali without a model:
/// dates in either calendar, days from today, tithis, festivals.
public enum AskParser {
    /// The question's structure, or nil when NepalKit can't read it without help.
    /// A date, tithi or offset counts only when every word is one NepalKit
    /// knows, so "Janai Purnima" is a festival and not a Purnima; any other
    /// words are a festival's name.
    public static func parse(_ text: String) -> AskQuery? {
        let words = words(text)
        let meaningful = words.filter { !AskVocabulary.filler.contains($0) && !AskVocabulary.suffixes.contains($0) }
        guard !meaningful.isEmpty else { return nil }
        guard meaningful.allSatisfy(isRecognized) else {
            return .festival(meaningful.map(droppingGenitive).joined(separator: " "))
        }
        return structured(words)
    }

    private static func structured(_ words: [String]) -> AskQuery? {
        if let tithi = namedTithi(words) { return tithi }
        let date = date(words)
        let offset = offset(words)
        if words.contains(where: AskVocabulary.tithiWords.contains) {
            return .tithi(date, offset: offset ?? 0)
        }
        if let date {
            return words.contains(where: AskVocabulary.untilWords.contains) ? .daysUntil(date) : .day(date)
        }
        if let offset { return .relative(offset) }
        return words.contains(where: AskVocabulary.upcomingWords.contains) ? .upcoming : nil
    }

    private static func isRecognized(_ word: String) -> Bool {
        isKnown(word) || Int(word) != nil || word.contains(where: { $0 == "-" || $0 == "/" })
            || AskVocabulary.pakshas[word] != nil || AskVocabulary.gregorianMonths[word] != nil
            || [AskVocabulary.forward, AskVocabulary.backward, AskVocabulary.untilWords, AskVocabulary.upcomingWords,
                AskVocabulary.bikramSambatMarks, AskVocabulary.gregorianMarks].contains { $0.contains(word) }
    }

    /// "दशैंको" as "दशैं", for a festival's name.
    private static func droppingGenitive(_ word: String) -> String {
        for ending in ["को", "का", "की"] where word.hasSuffix(ending) && word.count > ending.count + 1 {
            return String(word.dropLast(ending.count))
        }
        return word
    }

    /// Lowercased words, with Devanagari digits as Latin ones, punctuation
    /// dropped, and known Nepali endings split off.
    public static func words(_ text: String) -> [String] {
        var cleaned = ""
        for character in text.lowercased() {
            if let digit = devanagariDigits[character] {
                cleaned.append(digit)
            } else if punctuation.contains(character) {
                cleaned.append(" ")
            } else {
                cleaned.append(character)
            }
        }
        for (phrase, word) in phrases { cleaned = cleaned.replacing(phrase, with: word) }
        return cleaned.split(whereSeparator: \.isWhitespace).flatMap { splitEnding(String($0)) }
    }

    private static let devanagariDigits: [Character: Character] = Dictionary(
        uniqueKeysWithValues: zip("०१२३४५६७८९", "0123456789")
    )
    private static let punctuation: Set<Character> = [",", "?", "!", "।", "॥", ".", ";", ":", "'", "\"", "(", ")", "’", "‘"]
    private static let phrases = [
        ("day after tomorrow", "parsi"), ("day before yesterday", "asti"), ("how many", "howmany"),
        ("बि सं", "बिसं"), ("वि सं", "विसं"), ("ई सं", "ईसं"),
    ]

    private static func splitEnding(_ word: String) -> [String] {
        guard !isKnown(word) else { return [word] }
        for suffix in AskVocabulary.suffixes where word.hasSuffix(suffix) && word.count > suffix.count {
            let stem = String(word.dropLast(suffix.count))
            if isKnown(stem) || Int(stem) != nil { return [stem, suffix] }
        }
        return [word]
    }

    private static func isKnown(_ word: String) -> Bool {
        AskVocabulary.relativeDays[word] != nil || AskVocabulary.dayUnits[word] != nil
            || AskVocabulary.tithiWords.contains(word) || AskVocabulary.bikramSambatMonths[word] != nil
            || AskVocabulary.tithis[word] != nil || AskVocabulary.newMoon.contains(word)
    }

    private static func namedTithi(_ words: [String]) -> AskQuery? {
        let paksha = words.lazy.compactMap { AskVocabulary.pakshas[$0] }.first
        let lunarMonth = words.lazy.compactMap { AskVocabulary.bikramSambatMonths[$0] }.first
        if words.contains(where: AskVocabulary.newMoon.contains) {
            return .nextTithi(day: 15, paksha: .krishna, lunarMonth: lunarMonth)
        }
        guard let day = words.lazy.compactMap({ AskVocabulary.tithis[$0] }).first else { return nil }
        return .nextTithi(day: day, paksha: day == 15 ? (paksha ?? .shukla) : paksha, lunarMonth: lunarMonth)
    }
}
