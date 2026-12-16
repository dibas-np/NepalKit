// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitTools

/// Reads a question NepalKit's own parser can't, with Apple's on-device model.
protocol AskRouter: Sendable {
    func route(_ question: String, festivals: [String]) async -> AskRoute?
}

/// A model's reading of a question. It names what is asked and copies the
/// question's numbers; NepalKit checks it and works out every date itself.
nonisolated struct AskRoute: Equatable, Sendable {
    enum Kind: String, Sendable { case date, daysFromToday, daysUntil, tithi, nextTithi, festival, upcoming }

    var kind: Kind
    var calendar: CalendarKind?
    var year: Int?
    var month: Int?
    var day: Int?
    var days: Int?
    var tithiDay: Int?
    var paksha: Paksha?
    var lunarMonth: Int?
    var festival: String?

    /// The query, when every number that makes a date came from the question
    /// and any festival is one NepalKit knows; otherwise nil.
    func query(question: String, festivals: [String]) -> AskQuery? {
        let numbers = Self.numbers(in: question)
        guard [year, day].compactMap(\.self).allSatisfy(numbers.contains),
              days.map({ days in numbers.contains { $0 == abs(days) || $0 * 7 == abs(days) } }) ?? true,
              (month.map { (1 ... 12).contains($0) } ?? true), (lunarMonth.map { (1 ... 12).contains($0) } ?? true)
        else { return nil }
        switch kind {
        case .date: return date.map { .day($0) }
        case .daysUntil: return date.map { .daysUntil($0) }
        case .daysFromToday: return days.map { .relative($0) }
        case .tithi: return .tithi(date, offset: days ?? 0)
        case .nextTithi:
            guard let tithiDay, (1 ... 15).contains(tithiDay) else { return nil }
            return .nextTithi(day: tithiDay, paksha: paksha, lunarMonth: lunarMonth)
        case .festival:
            let known = festivals.first { $0.caseInsensitiveCompare(festival ?? "") == .orderedSame }
            return known.map { .festival($0) }
        case .upcoming: return .upcoming
        }
    }

    private var date: AskDate? {
        guard let month, let day else { return nil }
        return AskDate(calendar ?? .gregorian, year: year, month: month, day: day)
    }

    /// The numbers a question writes, in digits ("1st" too) or as words,
    /// with "a" or "an" for one ("in a week").
    static func numbers(in question: String) -> Set<Int> {
        var numbers = Set<Int>()
        for word in AskParser.words(question) {
            if let number = Int(word) ?? Int(word.dropLast(2)) ?? numberWords[word] { numbers.insert(number) }
        }
        return numbers
    }

    private static let numberWords: [String: Int] = {
        let names = [
            "a", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve", "thirteen",
            "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen", "twenty",
        ]
        var words = Dictionary(uniqueKeysWithValues: names.enumerated().map { ($1, $0 + 1) })
        words["an"] = 1
        words["one"] = 1
        words["thirty"] = 30
        words["first"] = 1
        words["second"] = 2
        words["third"] = 3
        return words
    }()
}
