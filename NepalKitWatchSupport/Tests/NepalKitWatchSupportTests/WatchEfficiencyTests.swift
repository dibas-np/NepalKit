// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import SwiftUI
import Testing
@testable import NepalKitWatchSupport

/// What lets the Watch do less: Always On redrawing at midnight, and a set
/// reminder plan left alone.
struct WatchEfficiencyTests {
    private let latin = DisplaySettings(digits: .latin, monthNames: .transliterated)

    @Test func alwaysOnRedrawsNowThenAtEachNepalMidnight() throws {
        // 06:00 UTC on 16 December 2026 is 11:45 in Nepal.
        let now = try #require(Calendar(identifier: .gregorian).date(from: DateComponents(
            timeZone: .gmt, year: 2026, month: 12, day: 16, hour: 6
        )))
        let entries = Array(NepalMidnightSchedule().entries(from: now, mode: .normal).prefix(3))
        #expect(entries.first == now)
        let firstMidnight: TimeInterval = 12 * 3600 + 15 * 60
        let gaps = entries.dropFirst().map { $0.timeIntervalSince(now) }
        #expect(gaps == [firstMidnight, firstMidnight + 86400])
    }

    @Test func aPlanIsKnownAgainUntilWhatItShowsChanges() throws {
        let now = try #require(Calendar(identifier: .gregorian).date(from: DateComponents(
            timeZone: .gmt, year: 2026, month: 12, day: 16, hour: 6
        )))
        let plan = WatchReminder.plan(now: now, localTimeZone: .gmt, settings: latin)
        #expect(!plan.isEmpty)
        #expect(WatchReminder.fingerprint(of: plan) == WatchReminder.fingerprint(of: WatchReminder.plan(now: now, localTimeZone: .gmt, settings: latin)))
        let devanagari = WatchReminder.plan(now: now, localTimeZone: .gmt, settings: DisplaySettings(digits: .devanagari, monthNames: .nepali))
        #expect(devanagari.map(\.id) == plan.map(\.id))
        #expect(WatchReminder.fingerprint(of: devanagari) != WatchReminder.fingerprint(of: plan))
        let elsewhere = WatchReminder.plan(now: now, localTimeZone: try #require(TimeZone(identifier: "Australia/Sydney")), settings: latin)
        #expect(WatchReminder.fingerprint(of: elsewhere) != WatchReminder.fingerprint(of: plan))
    }
}
