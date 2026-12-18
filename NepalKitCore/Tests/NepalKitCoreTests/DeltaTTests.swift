// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import Testing
@testable import NepalKitCore

/// TT − UT across the twentieth century, against the Espenak–Meeus values
/// at each polynomial's epoch, so the tithis of old birthdays stay right.
struct DeltaTTests {
    /// The Julian Day (UT) of 1 January of `year`, near enough for ΔT.
    private func julianDay(_ year: Double) -> Double { 2_451_545 + (year - 2000) * 365.25 }

    @Test func eachEraMeetsItsEpochValue() {
        let epochs: [(year: Double, seconds: Double)] = [(1900, -2.79), (1920, 21.20), (1950, 29.07), (1975, 45.45), (2000, 63.86)]
        for epoch in epochs {
            #expect(abs(Astronomy.deltaT(julianDayUT: julianDay(epoch.year)) - epoch.seconds) < 0.01, "\(epoch.year)")
        }
    }

    @Test func theEarthHasSlowedThroughTheCentury() throws {
        let years = stride(from: 1905.0, through: 2045, by: 10).map { Astronomy.deltaT(julianDayUT: julianDay($0)) }
        #expect(try #require(years.first) < #require(years.last))
        #expect(years.allSatisfy { (-5 ... 120).contains($0) })
    }
}
