// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore
import Testing
@testable import NepalKit

@MainActor
struct FamilyClocksTests {
    private func zone(_ identifier: String) throws -> TimeZone {
        try #require(TimeZone(identifier: identifier))
    }

    private let december16 = GregorianDate(year: 2026, month: 12, day: 16)

    /// The design's example: Sydney, Doha and London in December give 1:45 to 4:45 PM in Nepal.
    @Test func theBestTimeIsWhenEveryoneIsAwake() throws {
        let zones = [TimeZone.nepal, try zone("Australia/Sydney"), try zone("Asia/Qatar"), try zone("Europe/London")]
        let window = try #require(CallWindow.best(on: december16, in: .nepal, zones: zones))
        #expect(window.start == (try TestDates.utc(2026, 12, 16, 8, 0)))
        #expect(window.end == (try TestDates.utc(2026, 12, 16, 11, 0)))
        #expect(FamilyClocksModel.windowText(window, in: .nepal).contains("1:45"))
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

    @Test func peopleAreAddedOrderedMovedAndDeleted() throws {
        let model = FamilyClocksModel(container: try LocalStore.container(inMemory: true))
        #expect(model.bestWindow(now: .now, reference: .nepal) == nil)
        model.add(name: "Dai", city: "Sydney", timeZone: try zone("Australia/Sydney"))
        model.add(name: " ", city: "London", timeZone: try zone("Europe/London"))
        #expect(model.members.map(\.name) == ["Dai", "London"])
        model.move(from: [1], to: 0)
        #expect(model.members.map(\.name) == ["London", "Dai"])
        #expect(model.bestWindow(now: try TestDates.utc(2026, 12, 16, 6, 0), reference: .nepal) != nil)
        model.delete(model.members[0])
        #expect(model.members.map(\.name) == ["Dai"])
    }

    @Test func clocksSayWhenTheirDayDiffers() throws {
        let late = try TestDates.utc(2026, 12, 16, 15, 0)
        #expect(FamilyClocksModel.clock(for: try zone("Australia/Sydney"), now: late, reference: .nepal).day == "Tomorrow")
        #expect(FamilyClocksModel.clock(for: try zone("America/Los_Angeles"), now: try TestDates.utc(2026, 12, 16, 2, 0),
                                        reference: .nepal).day == "Yesterday")
        #expect(FamilyClocksModel.clock(for: .nepal, now: late, reference: .nepal).day == nil)
        #expect(FamilyClocksModel.city(of: try zone("America/New_York")) == "New York")
        #expect(FamilyClocksModel.city(of: .nepal) == "Kathmandu")
        #expect(FamilyClocksModel.city(of: .gmt) == "GMT")
    }

    @Test func citiesAreFoundByName() {
        #expect(TimeZoneSearch.matches("sydney").contains("Australia/Sydney"))
        #expect(TimeZoneSearch.label(for: "America/New_York") == "New York, America")
        #expect(TimeZoneSearch.matches("").count == TimeZoneSearch.limit)
        #expect(TimeZoneSearch.matches("zzzz").isEmpty)
    }

    @Test func theCallWindowReminderComesAtTheWindowsStart() throws {
        let planner = ReminderPlanner(
            remindsHolidays: false, remindsFestivals: false, remindsBirthdays: false, remindsCallWindow: true,
            familyZones: [try zone("Australia/Sydney"), try zone("Europe/London")]
        )
        let plan = planner.plan(events: [], now: try TestDates.utc(2026, 12, 16, 0, 15), timeZone: .nepal,
                                settings: DisplaySettings(digits: .latin, monthNames: .transliterated))
        #expect(plan.count == ReminderPlanner.callWindowDays)
        #expect(plan.first?.fireDate == (try TestDates.utc(2026, 12, 16, 8, 0)))
        #expect(plan.first?.category == .family)
        #expect(plan.first?.body.hasPrefix("Everyone is awake until") == true)
    }
}
