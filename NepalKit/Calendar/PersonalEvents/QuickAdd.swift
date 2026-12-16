// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore

/// Reads a line such as "Hajurba's birthday Kartik 4" or "Dentist 21 October"
/// into a draft: the date in either calendar, and the rest as its title.
enum QuickAdd {
    static func parse(_ text: String, today: BikramSambatDate, now: Date = .now, dataset: CalendarDataset = AppData.dataset) -> EventDraft? {
        let latin = CalendarSearch.latinDigits(text)
        let date = CalendarSearch.parseDates(latin, today: today, dataset: dataset).first ?? detectedDate(in: latin, now: now, dataset: dataset)
        guard let date else { return nil }
        let title = titleWords(latin).joined(separator: " ")
        let isBirthday = title.localizedStandardContains("birthday") || title.contains("जन्मदिन")
        return EventDraft(date: date, title: title, repeats: isBirthday ? .yearlyOnTithi : .never)
    }

    /// A relative or written-out Gregorian date Foundation recognises, such as "tomorrow".
    private static func detectedDate(in text: String, now: Date, dataset: CalendarDataset) -> BikramSambatDate? {
        guard let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.date.rawValue),
              let match = detector.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let found = match.date
        else { return nil }
        return BikramSambatDate.today(now: found, timeZone: .nepal, in: dataset)
    }

    /// The words that aren't part of the date.
    private static func titleWords(_ text: String) -> [String] {
        let months = Set((BikramSambatDate.monthNames(style: .transliterated) + BikramSambatDate.monthNames(style: .nepali)
            + GregorianDate.monthNames).map { $0.lowercased() })
        let relative: Set<String> = ["today", "tomorrow", "yesterday", "on"]
        return text.split(whereSeparator: \.isWhitespace).map(String.init).filter { word in
            let bare = word.lowercased().trimmingCharacters(in: .punctuationCharacters)
            let isMonth = bare.count >= 3 && months.contains { $0.hasPrefix(bare) }
            return Int(bare.split(separator: "-").first ?? "") == nil && !isMonth && !relative.contains(bare)
        }
    }
}
