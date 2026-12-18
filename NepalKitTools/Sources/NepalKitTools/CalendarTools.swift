// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore

/// The calendar answers NepalKit gives to Siri, Shortcuts, assistants and its
/// own on-device model. Every date comes from NepalKitCore; a tool that can't
/// answer from the data says so rather than guessing.
public struct CalendarTools: Sendable {
    public let dataset: CalendarDataset
    public let festivals: FestivalCalendar
    public let holidays: PublicHolidayCalendar
    /// The day "today" is, in the zone the person follows.
    public let today: GregorianDate

    public init(
        today: GregorianDate, dataset: CalendarDataset = .bundled, festivals: FestivalCalendar = .panchanga,
        holidays: PublicHolidayCalendar = .gazette
    ) {
        self.today = today
        self.dataset = dataset
        self.festivals = festivals
        self.holidays = holidays
    }

    /// Tools for today in `timeZone`, or nil if the clock is outside the Gregorian calendar.
    public init?(now: Date = .now, timeZone: TimeZone = .nepal) {
        guard let today = GregorianDate.today(now: now, timeZone: timeZone) else { return nil }
        self.init(today: today)
    }

    // MARK: Days

    /// The day `input` names, in both calendars.
    public func day(_ input: DayInput) throws(ToolFailure) -> DayFacts {
        try facts(input.resolve(in: dataset))
    }

    public func todayFacts() throws(ToolFailure) -> DayFacts {
        try day(DayInput(today))
    }

    /// The day `days` after (before, when negative) `input`.
    public func adding(_ days: Int, to input: DayInput) throws(ToolFailure) -> DayFacts {
        let start = try input.resolve(in: dataset)
        guard let gregorian = GregorianDate(start, in: dataset)?.advanced(byDays: days),
              let date = BikramSambatDate(gregorian, in: dataset)
        else { throw ToolFailure(DayInput.outside(dataset)) }
        return try facts(date)
    }

    /// Days from `start` to `end`, negative when `end` is earlier.
    public func days(from start: DayInput, to end: DayInput) throws(ToolFailure) -> Int {
        let first = try day(start), last = try day(end)
        guard let from = first.daysFromToday, let to = last.daysFromToday else { throw ToolFailure(DayInput.outside(dataset)) }
        return to - from
    }

    // MARK: Festivals

    /// The next time a festival or holiday matching `name` falls, from today:
    /// English or Nepali, whole or part of the name.
    public func festival(named name: String) throws(ToolFailure) -> DayFacts {
        let query = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty, let start = BikramSambatDate(today, in: dataset) else { throw ToolFailure("Which festival?") }
        if let date = observanceDays().filter({ $0 >= start }).sorted().first(where: { observes($0, query) }) { return try facts(date) }
        throw ToolFailure("NepalKit has no date ahead for \(query); its festival data runs through \(festivals.years.max() ?? 0) BS.")
    }

    /// The last time before today a festival or holiday matching `name` fell,
    /// and its name there, so a question about one that has passed can say when it was.
    public func lastFestival(named name: String) -> (observance: DayFacts.Observance, day: DayFacts)? {
        let query = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty, let start = BikramSambatDate(today, in: dataset),
              let date = observanceDays().filter({ $0 < start }).sorted(by: >).first(where: { observes($0, query) }),
              let day = try? facts(date),
              let observance = day.observances.first(where: { Self.name($0.english, matches: query) || Self.name($0.nepali, matches: query) })
        else { return nil }
        return (observance, day)
    }

    private func observanceDays() -> Set<BikramSambatDate> {
        Set(festivals.allEntries.map(\.day)).union(holidays.allEntries.map(\.day))
    }

    private func observes(_ date: BikramSambatDate, _ query: String) -> Bool {
        holidays.observances(on: date, festivals: festivals)
            .contains { Self.name($0.english, matches: query) || Self.name($0.nepali, matches: query) }
    }

    /// The English names of the festivals and holidays from today on, once
    /// each, soonest first: the only names a model may give back.
    public func festivalNames() -> [String] {
        guard let start = BikramSambatDate(today, in: dataset) else { return [] }
        let days = Set(festivals.allEntries.map(\.day)).union(holidays.allEntries.map(\.day)).filter { $0 >= start }.sorted()
        var seen = Set<String>()
        return days.flatMap { holidays.observances(on: $0, festivals: festivals).map(\.english) }.filter { seen.insert($0).inserted }
    }

    /// Whether every word of the query is in `name`, punctuation aside: "holi
    /// tarai" finds "Holi (Tarai)". A Latin word must be a whole word of the
    /// name, or the start of one from five letters, so "Holi" isn't "holiday";
    /// Devanagari may be part of a word, as names like कागतिहार run together.
    static func name(_ name: String, matches query: String) -> Bool {
        let nameWords = AskParser.words(name), queryWords = AskParser.words(query)
        return !queryWords.isEmpty && queryWords.allSatisfy { word in
            if word.unicodeScalars.contains(where: { (0x0900 ... 0x097F).contains($0.value) }) {
                return nameWords.contains { $0.contains(word) }
            }
            return nameWords.contains { $0 == word || (word.count >= 5 && $0.hasPrefix(word)) }
        }
    }

    /// The next `count` days with a festival or public holiday after today.
    public func upcoming(_ count: Int = 5) -> [DayFacts] {
        UpcomingObservances.next(max(1, min(count, 30)), after: today, dataset: dataset, festivals: festivals, holidays: holidays)
            .compactMap { DayFacts($0.date, today: today, dataset: dataset, festivals: festivals, holidays: holidays) }
    }

    // MARK: Tithi

    /// The sunrise tithi, lunar month and nakshatra of `input` at Kathmandu.
    public func tithi(on input: DayInput) throws(ToolFailure) -> TithiFacts {
        let date = try input.resolve(in: dataset)
        guard let panchang = DayPanchang(date, in: dataset), let day = DayFacts(date, today: today, dataset: dataset) else {
            throw ToolFailure(DayInput.outside(dataset))
        }
        return TithiFacts(panchang, day: day)
    }

    /// The next `count` days a tithi falls on from today: in `lunarMonth`
    /// (1 Baisakh … 12 Chaitra) each year, or every lunar month without one.
    public func nextDates(of tithi: Tithi, lunarMonth: Int? = nil, count: Int = 3) throws(ToolFailure) -> [DayFacts] {
        let recurrence: LunarRecurrence
        if let lunarMonth {
            guard let day = LunarDay(month: lunarMonth, tithi: tithi) else { throw ToolFailure("A lunar month is 1 (Baisakh) through 12 (Chaitra).") }
            recurrence = .yearly(day)
        } else {
            recurrence = .monthly(tithi)
        }
        guard let start = BikramSambatDate(today, in: dataset) else { throw ToolFailure(DayInput.outside(dataset)) }
        let dates = recurrence.occurrences(from: start, count: max(1, min(count, 12)), in: dataset)
        guard !dates.isEmpty else { throw ToolFailure(DayInput.outside(dataset)) }
        return try dates.map { date throws(ToolFailure) in try facts(date) }
    }

    // MARK: Family

    /// The longest stretch of today, in `reference`, when everyone in `zones`
    /// is awake (8 AM to 10 PM where each lives).
    public func callWindow(zones: [TimeZone], reference: TimeZone) throws(ToolFailure) -> DateInterval {
        guard let window = CallWindow.best(on: today, in: reference, zones: [reference] + zones) else {
            throw ToolFailure("There's no hour today when everyone is awake.")
        }
        return window
    }

    private func facts(_ date: BikramSambatDate) throws(ToolFailure) -> DayFacts {
        guard let facts = DayFacts(date, today: today, dataset: dataset, festivals: festivals, holidays: holidays) else {
            throw ToolFailure(DayInput.outside(dataset))
        }
        return facts
    }
}
