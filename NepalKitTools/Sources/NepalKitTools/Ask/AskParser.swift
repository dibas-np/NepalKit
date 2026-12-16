// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore

/// Reads a question in English, Nepali or romanised Nepali without a model:
/// dates in either calendar, days from today, tithis, festivals.
public enum AskParser {
    /// The question's structure, or nil when NepalKit can't read it without help.
    /// A date, tithi or offset counts only when it uses every word that isn't
    /// filler, so "Janai Purnima" is a festival and not a Purnima, and
    /// "5 days after 1 Magh" is declined rather than read as 5 Magh. Words
    /// NepalKit doesn't know are a festival's name.
    public static func parse(_ text: String) -> AskQuery? {
        let words = words(text)
        let meaningful = Set(words.indices.filter { !AskVocabulary.filler.contains(words[$0]) && !AskVocabulary.suffixes.contains(words[$0]) })
        guard !meaningful.isEmpty else { return nil }
        guard meaningful.allSatisfy({ isRecognized(words[$0]) }) else {
            let name = festivalName(meaningful.sorted().map { words[$0] })
            return .festival(aliases[name] ?? name)
        }
        guard let reading = structured(words), meaningful.isSubset(of: reading.used) else { return nil }
        return reading.value
    }

    /// A festival's name as the question writes it, without filler or endings.
    private static func festivalName(_ words: [String]) -> String {
        words.filter { !AskVocabulary.filler.contains($0) && !AskVocabulary.suffixes.contains($0) }
            .map(droppingGenitive).joined(separator: " ")
    }

    /// Other names for festivals, read the same way, so "Nepal Sambat New Year"
    /// is not taken for "new year".
    private static let aliases = Dictionary(
        AskVocabulary.festivalAliases.map { (festivalName(words($0.key)), $0.value) }, uniquingKeysWith: { first, _ in first }
    )

    /// A reading, and the words it used.
    struct Reading<Value> {
        let value: Value
        let used: Set<Int>
    }

    private static func structured(_ words: [String]) -> Reading<AskQuery>? {
        let date = date(words), offset = offset(words)
        let tithiWords = indices(words, AskVocabulary.tithiWords)
        if let tithi = namedTithi(words) {
            guard date == nil, offset == nil else { return nil }
            return Reading(value: tithi.value, used: tithi.used.union(tithiWords))
        }
        guard date == nil || offset == nil else { return nil }
        let used = (date?.used ?? []).union(offset?.used ?? [])
        if !tithiWords.isEmpty {
            return Reading(value: .tithi(date?.value, offset: offset?.value ?? 0), used: used.union(tithiWords))
        }
        let until = indices(words, AskVocabulary.untilWords)
        if let date {
            return Reading(value: until.isEmpty ? .day(date.value) : .daysUntil(date.value), used: used.union(until))
        }
        if let offset { return Reading(value: .relative(offset.value), used: used) }
        let upcoming = indices(words, AskVocabulary.upcomingWords)
        return upcoming.isEmpty ? nil : Reading(value: .upcoming, used: upcoming)
    }

    static func indices(_ words: [String], _ vocabulary: Set<String>) -> Set<Int> {
        Set(words.indices.filter { vocabulary.contains(words[$0]) })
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
        cleaned = " \(cleaned) "
        for (phrase, word) in phrases { cleaned = cleaned.replacing(" \(phrase) ", with: " \(word) ") }
        return cleaned.split(whereSeparator: \.isWhitespace).flatMap { splitEnding(String($0)) }
    }

    private static let devanagariDigits: [Character: Character] = Dictionary(
        uniqueKeysWithValues: zip("०१२३४५६७८९", "0123456789")
    )
    private static let punctuation: Set<Character> = [",", "?", "!", "।", "॥", ".", ";", ":", "'", "\"", "(", ")", "’", "‘"]
    private static let phrases = [
        ("day after tomorrow", "parsi"), ("day before yesterday", "asti"), ("how many", "howmany"),
        ("full moon", "purnima"), ("new moon", "aunsi"), ("a week", "1 week"), ("a fortnight", "2 weeks"),
        ("fortnight", "2 weeks"), ("from today", "later"), ("from now", "later"),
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

    private static func namedTithi(_ words: [String]) -> Reading<AskQuery>? {
        let paksha = words.indices.first { AskVocabulary.pakshas[words[$0]] != nil }
        let lunarMonth = words.indices.first { AskVocabulary.bikramSambatMonths[words[$0]] != nil }
        let month = lunarMonth.flatMap { AskVocabulary.bikramSambatMonths[words[$0]] }
        let used = Set([paksha, lunarMonth].compactMap(\.self))
        if let newMoon = words.indices.first(where: { AskVocabulary.newMoon.contains(words[$0]) }) {
            return Reading(value: .nextTithi(day: 15, paksha: .krishna, lunarMonth: month), used: used.union([newMoon]))
        }
        guard let index = words.indices.first(where: { AskVocabulary.tithis[words[$0]] != nil }),
              let day = AskVocabulary.tithis[words[index]]
        else { return nil }
        let named = paksha.flatMap { AskVocabulary.pakshas[words[$0]] }
        return Reading(value: .nextTithi(day: day, paksha: day == 15 ? (named ?? .shukla) : named, lunarMonth: month), used: used.union([index]))
    }
}
