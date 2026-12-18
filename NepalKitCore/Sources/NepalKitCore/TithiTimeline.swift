// SPDX-License-Identifier: MIT
// Copyright (C) 2026 Dibas Sigdel
import Foundation

/// Every tithi as it falls, worked out a lunation at a time and kept, so the
/// dates of a tithi birthday are looked up rather than solved for again.
/// Solving where tithis begin and end is nearly all the work of a lunar date,
/// and every tithi date a person keeps shares the same few lunations.
final class TithiTimeline: @unchecked Sendable {
    static let shared = TithiTimeline()

    struct Entry {
        /// 1 (Shukla Pratipada) through 30 (Aunsi).
        let tithi: Int
        let starts: Double
        let ends: Double
        /// The Kathmandu day it falls on: the first sunrise inside it, or the
        /// day it passes in when it holds no sunrise.
        let day: GregorianDate?
        let month: LunarMonth
    }

    /// Guards `lunations`; work is done under it, as the callers are few.
    private let lock = NSLock()
    private var lunations: [Int: [Entry]] = [:]

    private static let synodicMonth = 29.530588853
    /// The new moon of 6 January 2000, as a Julian day.
    private static let epochNewMoon = 2451550.09765

    /// How many lunations have been worked out, each once.
    var lunationCount: Int {
        lock.lock()
        defer { lock.unlock() }
        return lunations.count
    }

    /// The first time `tithi` is in force after `jd`: in the lunation `jd`
    /// falls in, or the next, since every tithi comes once in each.
    func next(_ tithi: Tithi, after jd: Double) -> Entry? {
        let near = Int(((jd - Self.epochNewMoon) / Self.synodicMonth).rounded(.down))
        // The mean lunation can be a day off the true one, so look one before and two after.
        return (near - 1 ... near + 2).lazy
            .compactMap { self.entries(in: $0).first { $0.tithi == tithi.number && $0.starts > jd } }
            .first
    }

    /// The thirty tithis from the `index`th new moon after the epoch to the next.
    private func entries(in index: Int) -> [Entry] {
        lock.lock()
        defer { lock.unlock() }
        if let cached = lunations[index] { return cached }
        // The true new moon is within a day of the mean one.
        var boundaries = [Astronomy.nextElongation(0, after: Self.epochNewMoon + Double(index) * Self.synodicMonth - 3)]
        for number in 1 ... 30 {
            boundaries.append(Astronomy.nextElongation(Double(number % 30) * 12, after: boundaries[number - 1]))
        }
        let entries = (1 ... 30).map { number in
            let starts = boundaries[number - 1], ends = boundaries[number]
            let before = Self.kathmanduDay(containing: starts)
            let after = before?.advanced(byDays: 1)
            let day = after.flatMap { Self.sunrise(on: $0) }.map { $0 < ends } == true ? after : before
            // As `Tithi.paksha`: 1–15 Shukla, 16–30 Krishna.
            let paksha: Paksha = number <= 15 ? .shukla : .krishna
            return Entry(tithi: number, starts: starts, ends: ends, day: day,
                         month: DayPanchang.lunarMonth(at: (starts + ends) / 2, paksha: paksha))
        }
        lunations[index] = entries
        return entries
    }

    /// The Kathmandu day, sunrise to sunrise, that `jd` falls in.
    private static func kathmanduDay(containing jd: Double) -> GregorianDate? {
        GregorianDate.today(now: Astronomy.date(julianDay: jd), timeZone: .nepal).flatMap { civil in
            sunrise(on: civil).map { jd < $0 } == true ? civil.advanced(byDays: -1) : civil
        }
    }

    private static func sunrise(on day: GregorianDate) -> Double? {
        day.noonUTC.flatMap { noon in
            let localNoon = Astronomy.julianDay(noon) - Double(TimeZone.nepal.secondsFromGMT()) / 86400
            return Astronomy.sunriseAndSunset(nearJulianDay: localNoon)?.rise
        }
    }
}
