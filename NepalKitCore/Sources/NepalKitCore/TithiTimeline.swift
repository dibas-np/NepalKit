// SPDX-License-Identifier: MIT
// Copyright (C) 2026 Dibas Sigdel
import Foundation

final class TithiTimeline: @unchecked Sendable {
    static let shared = TithiTimeline()

    struct Entry {
        let tithi: Int
        let starts: Double
        let ends: Double
        let day: GregorianDate?
        let month: LunarMonth
    }

    private let lock = NSLock()
    private var lunations: [Int: [Entry]] = [:]

    private static let synodicMonth = 29.530588853
    private static let epochNewMoon = 2451550.09765

    var lunationCount: Int {
        lock.lock()
        defer { lock.unlock() }
        return lunations.count
    }

    func next(_ tithi: Tithi, after jd: Double) -> Entry? {
        let near = Int(((jd - Self.epochNewMoon) / Self.synodicMonth).rounded(.down))
        return (near - 1 ... near + 2).lazy
            .compactMap { self.entries(in: $0).first { $0.tithi == tithi.number && $0.starts > jd } }
            .first
    }

    private func entries(in index: Int) -> [Entry] {
        lock.lock()
        defer { lock.unlock() }
        if let cached = lunations[index] { return cached }
        var boundaries = [Astronomy.nextElongation(0, after: Self.epochNewMoon + Double(index) * Self.synodicMonth - 3)]
        for number in 1 ... 30 {
            boundaries.append(Astronomy.nextElongation(Double(number % 30) * 12, after: boundaries[number - 1]))
        }
        let entries = (1 ... 30).map { number in
            let starts = boundaries[number - 1], ends = boundaries[number]
            let before = Self.kathmanduDay(containing: starts)
            let after = before?.advanced(byDays: 1)
            let day = after.flatMap { Self.sunrise(on: $0) }.map { $0 < ends } == true ? after : before
            let paksha: Paksha = number <= 15 ? .shukla : .krishna
            return Entry(tithi: number, starts: starts, ends: ends, day: day,
                         month: DayPanchang.lunarMonth(at: (starts + ends) / 2, paksha: paksha))
        }
        lunations[index] = entries
        return entries
    }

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
