// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import Testing
@testable import NepalKitStore

struct SharedTests {
    private func defaults() throws -> UserDefaults {
        try #require(UserDefaults(suiteName: FileManager.default.temporaryDirectory.appending(path: UUID().uuidString).path))
    }

    @Test func widgetsReadTheAppsDisplaySettings() throws {
        let defaults = try defaults()
        #expect(SharedSettings.display(in: defaults) == DisplaySettings(digits: .latin, monthNames: .transliterated))
        defaults.set("devanagari", forKey: "digitScript")
        defaults.set("nepali", forKey: "monthNameStyle")
        #expect(SharedSettings.display(in: defaults) == DisplaySettings(digits: .devanagari, monthNames: .nepali))
        #expect(SharedSettings.timeZone(in: defaults) == .nepal)
        defaults.set("local", forKey: "timeReference")
        let sydney = try #require(TimeZone(identifier: "Australia/Sydney"))
        #expect(SharedSettings.timeZone(in: defaults, local: sydney) == sydney)
    }

    @Test func upcomingObservancesSkipEmptyDays() {
        let today = GregorianDate(year: 2026, month: 12, day: 16)
        let next = UpcomingObservances.next(3, after: today)
        #expect(next.count == 3)
        #expect(next.allSatisfy { $0.daysAway > 0 })
        #expect(next.map(\.daysAway) == next.map(\.daysAway).sorted())
        #expect(next.first?.isPublicHoliday == true)
        #expect(UpcomingObservances.next(3, after: GregorianDate(year: 2100, month: 1, day: 1)).isEmpty)
    }

    @Test func theCountdownFindsTheNextFestivalByName() throws {
        let today = GregorianDate(year: 2026, month: 12, day: 16)
        let maghe = try #require(UpcomingObservances.countdown(to: "Maghe Sankranti", from: today))
        #expect(maghe.daysAway == 30)
        #expect(maghe.date == BikramSambatDate(year: 2083, month: 10, day: 1))
        #expect(UpcomingObservances.countdown(to: "Not a festival", from: today) == nil)
        #expect(UpcomingObservances.countdown(to: "Maghe Sankranti", from: GregorianDate(year: 2100, month: 1, day: 1)) == nil)
    }

    @Test func linksRoundTrip() throws {
        let date = BikramSambatDate(year: 2083, month: 9, day: 6)
        #expect(AppLink(AppLink.calendar(date).url) == .calendar(date))
        #expect(AppLink(try #require(URL(string: "nepalkit://elsewhere/2083-9-6"))) == nil)
        #expect(AppLink(try #require(URL(string: "nepalkit://calendar/2083-9"))) == nil)
        for date in ["2083-13-1", "2083-0-1", "2083-9-40", "2083-9-0", "3000-1-1"] {
            #expect(AppLink(try #require(URL(string: "nepalkit://calendar/\(date)"))) == nil)
        }
        #expect(AppLink(try #require(URL(string: "https://converter"))) == nil)
        #expect(AppLink.converter.url.absoluteString == "nepalkit://converter")
        #expect(AppLink(AppLink.converter.url) == .converter)
    }
}
