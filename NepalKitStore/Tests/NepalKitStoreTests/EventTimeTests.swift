// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import Testing
@testable import NepalKitStore

struct EventTimeTests {
    private let poush14 = BikramSambatDate(year: 2083, month: 9, day: 14)

    @Test func aTimeIsReadOnItsOwnZonesClock() throws {
        let utc = Date(timeIntervalSince1970: 1_798_502_400)
        let evening = EventTime(startMinute: 19 * 60, durationMinutes: 90, timeZone: .nepal)
        let span = try #require(evening.span(startingOn: poush14))
        #expect(span.start == utc.addingTimeInterval((13 * 60 + 15) * 60) && span.duration == 5400)
        let london = try #require(TimeZone(identifier: "Europe/London"))
        #expect(EventTime(startMinute: 0, durationMinutes: 0, timeZone: london).span(startingOn: poush14)
            == DateInterval(start: utc, duration: 0))
        #expect(evening.span(startingOn: BikramSambatDate(year: 2200, month: 1, day: 1)) == nil)
    }

    @Test func anEndStaysAtItsHourWhenTheClocksChange() throws {
        let london = try #require(TimeZone(identifier: "Europe/London"))
        let spring = try #require(BikramSambatDate(GregorianDate(year: 2027, month: 3, day: 27)))
        let night = EventTime(startMinute: 23 * 60, durationMinutes: 7 * 60, timeZone: london)
        #expect(night.span(startingOn: spring)?.duration == 21_600.0)
        let autumn = try #require(BikramSambatDate(GregorianDate(year: 2026, month: 10, day: 24)))
        #expect(night.span(startingOn: autumn)?.duration == 28_800.0)
    }

    @Test func anEventKeepsItsTimeAndIsAllDayWithoutOne() throws {
        let event = PersonalEvent(title: "Call", date: poush14)
        #expect(event.time == nil)
        let sydney = try #require(TimeZone(identifier: "Australia/Sydney"))
        event.time = EventTime(startMinute: 450, durationMinutes: 45, timeZone: sydney)
        #expect(event.time == EventTime(startMinute: 450, durationMinutes: 45, timeZone: sydney))
        event.timeZoneIdentifier = "Not/AZone"
        #expect(event.time?.timeZone == .nepal)
        event.time = nil
        #expect(event.time == nil && event.startMinute == nil)
    }
}
