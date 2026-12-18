// SPDX-License-Identifier: MIT
// Copyright (C) 2026 Dibas Sigdel
import Foundation
@testable import NepalKitCore
import Testing

/// Timings of the calculations the apps lean on, printed for comparing builds.
/// Run with scripts/benchmark.sh (an optimized build); skipped otherwise.
@Suite(.enabled(if: ProcessInfo.processInfo.environment["NEPALKIT_BENCHMARK"] != nil))
struct Benchmarks {
    private func report(_ name: String, repeats: Int = 1, _ work: () throws -> Void) rethrows {
        let clock = ContinuousClock()
        var best = Duration.seconds(3600)
        for _ in 0 ..< max(1, repeats) {
            let start = clock.now
            try work()
            best = min(best, start.duration(to: clock.now))
        }
        print("BENCH \(name): \(best.formatted(.units(allowed: [.milliseconds, .microseconds], width: .narrow, fractionalPart: .show(length: 2))))")
    }

    @Test func calculations() throws {
        let days = (0 ..< 1826).compactMap { GregorianDate(year: 2023, month: 4, day: 14).advanced(byDays: $0) }
        try report("AD→BS, 1826 days", repeats: 5) { for day in days { _ = try #require(BikramSambatDate(day)) } }
        let dates = days.compactMap { BikramSambatDate($0) }
        try report("BS→AD, 1826 days", repeats: 5) { for date in dates { _ = try #require(GregorianDate(date)) } }
        report("Day panchang, 365 days", repeats: 3) { for date in dates.prefix(365) { _ = DayPanchang(date) } }

        let rules: [LunarRecurrence] = try (0 ..< 400).map { index in
            let tithi = try #require(Tithi(number: index % 30 + 1))
            return index.isMultiple(of: 2) ? .monthly(tithi) : .yearly(try #require(LunarDay(month: index % 12 + 1, tithi: tithi)))
        }
        let from = BikramSambatDate(year: 2083, month: 9, day: 1)
        report("Tithi dates, 400 events × 3, first time") { for rule in rules { _ = rule.occurrences(from: from, count: 3) } }
        report("Tithi dates, 400 events × 3, again", repeats: 5) { for rule in rules { _ = rule.occurrences(from: from, count: 3) } }
    }
}
