// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import Testing
@testable import NepalKitStore

struct CallWindowTests {
    private func zone(_ identifier: String) throws -> TimeZone {
        try #require(TimeZone(identifier: identifier))
    }

    private func utc(_ hour: Int) throws -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try zone("UTC")
        return try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 16, hour: hour)))
    }

    private let december16 = GregorianDate(year: 2026, month: 12, day: 16)

    /// The design's example: Sydney, Doha and London in December give 1:45 to 4:45 PM in Nepal.
    @Test func theBestTimeIsWhenEveryoneIsAwake() throws {
        let zones = [TimeZone.nepal, try zone("Australia/Sydney"), try zone("Asia/Qatar"), try zone("Europe/London")]
        let window = try #require(CallWindow.best(on: december16, in: .nepal, zones: zones))
        #expect(window.start == (try utc(8)))
        #expect(window.end == (try utc(11)))
    }

    @Test func farApartZonesMayNeverOverlap() throws {
        // Two 14-hour days always overlap, but three eight hours apart share no hour.
        let zones = [try zone("Europe/London"), try zone("Asia/Singapore"), try zone("America/Los_Angeles")]
        #expect(CallWindow.best(on: december16, in: .nepal, zones: zones) == nil)
        let alone = try #require(CallWindow.best(on: december16, in: .nepal, zones: [.nepal]))
        #expect(alone.duration == 14 * 3600, "\(alone)")
    }

    @Test func theStripShadesEachPersonsWakingHours() throws {
        let nepal = CallWindow.awakeSpans(of: .nepal, on: december16, in: .nepal)
        #expect(nepal == [8.0 / 24 ... 22.0 / 24])
        let london = CallWindow.awakeSpans(of: try zone("Europe/London"), on: december16, in: .nepal)
        // London's 8 AM is 1:45 PM in Nepal, and its day runs past Nepal's midnight.
        #expect(london.contains { $0.lowerBound == 13.75 / 24 })
        // The evening before in London runs into Nepal's early hours.
        #expect(london.first?.lowerBound == 0)
        #expect(london.last?.upperBound == 1)
    }
}
