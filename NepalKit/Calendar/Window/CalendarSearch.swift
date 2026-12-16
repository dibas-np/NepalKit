// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore

/// Something the calendar's search found: a date, or a festival on one.
struct CalendarSearchResult: Identifiable, Hashable {
    let title: String
    let detail: String
    let date: BikramSambatDate

    var id: String { "\(title)-\(date.year)-\(date.month)-\(date.day)" }
}

/// Finds dates typed in either calendar and either script, such as
/// "4 Kartik 2083", "कात्तिक ४", "21 October 2026" or "2083-07-04", and
/// festivals by name.
enum CalendarSearch {
    static let limit = 20

    static func results(
        for query: String, today: BikramSambatDate?, settings: DisplaySettings, dataset: CalendarDataset = AppData.dataset,
        festivals: FestivalCalendar = .panchanga, holidays: PublicHolidayCalendar = .gazette
    ) -> [CalendarSearchResult] {
        let text = latinDigits(query).trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return [] }
        let dates = parseDates(text, today: today, dataset: dataset).map { date in
            CalendarSearchResult(
                title: date.formatted(settings),
                detail: GregorianDate(date, in: dataset)?.formatted(digits: settings.digits) ?? "",
                date: date
            )
        }
        let days = Set(festivals.allEntries.map(\.day)).union(holidays.allEntries.map(\.day)).sorted()
        let named = days.flatMap { day in
            holidays.observances(on: day, festivals: festivals)
                .filter { $0.english.localizedStandardContains(query) || $0.nepali.localizedStandardContains(query) }
                .map { CalendarSearchResult(title: $0.name(style: settings.monthNames), detail: day.formatted(settings), date: day) }
        }
        return Array((dates + named).prefix(limit))
    }

    static func latinDigits(_ text: String) -> String {
        String(text.map { character in
            guard let index = "०१२३४५६७८९".firstIndex(of: character) else { return character }
            return Character(String("०१२३४५६७८९".distance(from: "०१२३४५६७८९".startIndex, to: index)))
        })
    }

    /// The dates `text` names. Numbers alone, as in 2083-07-04, can be either
    /// calendar, so both are offered when both exist.
    static func parseDates(_ text: String, today: BikramSambatDate?, dataset: CalendarDataset) -> [BikramSambatDate] {
        let words = text.split { !$0.isLetter && !$0.isNumber }.map(String.init)
        let numbers = words.compactMap { Int($0) }
        let names = words.filter { $0.first?.isLetter == true }
        let year = numbers.first { $0 > 31 }
        let day = numbers.first { (1 ... 32).contains($0) }

        if let month = names.lazy.compactMap(bikramSambatMonth).first {
            guard let day else { return [] }
            return validBS(year ?? today?.year, month, day, dataset).map { [$0] } ?? []
        }
        if let month = names.lazy.compactMap(gregorianMonth).first {
            guard let day else { return [] }
            let gregorianYear = year ?? today.flatMap { GregorianDate($0, in: dataset)?.year }
            return gregorianYear.flatMap { validAD($0, month, day, dataset) }.map { [$0] } ?? []
        }
        guard names.isEmpty, numbers.count == 3, let first = numbers.first, first > 31 else { return [] }
        let (month, date) = (numbers[1], numbers[2])
        let candidates = [validBS(first, month, date, dataset), validAD(first, month, date, dataset)].compactMap { $0 }
        return Array(Set(candidates)).sorted()
    }

    private static func bikramSambatMonth(_ word: String) -> Int? {
        month(word, in: BikramSambatDate.monthNames(style: .transliterated) + BikramSambatDate.monthNames(style: .nepali))
    }

    private static func gregorianMonth(_ word: String) -> Int? {
        month(word, in: GregorianDate.monthNames)
    }

    /// The month whose name starts with `word`, three letters or more, or the whole Nepali name.
    private static func month(_ word: String, in names: [String]) -> Int? {
        guard word.count >= 3 || names.contains(word) else { return nil }
        return names.firstIndex { $0.lowercased().hasPrefix(word.lowercased()) }.map { $0 % 12 + 1 }
    }

    private static func validBS(_ year: Int?, _ month: Int, _ day: Int, _ dataset: CalendarDataset) -> BikramSambatDate? {
        guard let year else { return nil }
        let date = BikramSambatDate(year: year, month: month, day: day)
        return GregorianDate(date, in: dataset) == nil ? nil : date
    }

    private static func validAD(_ year: Int, _ month: Int, _ day: Int, _ dataset: CalendarDataset) -> BikramSambatDate? {
        guard (1 ... 12).contains(month), let length = GregorianDate.daysInMonth(year: year, month: month), (1 ... length).contains(day)
        else { return nil }
        return BikramSambatDate(GregorianDate(year: year, month: month, day: day), in: dataset)
    }
}
