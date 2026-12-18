// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import CoreData
import Foundation
import NepalKitCore
import NepalKitStore
import SwiftData
import Testing
@testable import NepalKit

@MainActor
struct FamilyClocksTests {
    private func zone(_ identifier: String) throws -> TimeZone {
        try #require(TimeZone(identifier: identifier))
    }

    private let december16 = GregorianDate(year: 2026, month: 12, day: 16)

    @Test func theWindowReadsAsAStretchOfTime() throws {
        let window = DateInterval(start: try TestDates.utc(2026, 12, 16, 8, 0), end: try TestDates.utc(2026, 12, 16, 11, 0))
        #expect(FamilyClocksModel.windowText(window, in: .nepal).contains("1:45"))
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

    @Test func iCloudsChangesArriveAndTheSameCityFromSetupIsKeptOnce() async throws {
        let container = try LocalStore.container(inMemory: true)
        let model = FamilyClocksModel(container: container)
        model.add(name: "Kathmandu", city: "Kathmandu", timeZone: .nepal)
        // Another Mac's setup added the same city, and someone else; iCloud brings both in.
        let other = ModelContext(container)
        other.insert(FamilyMember(name: "Kathmandu", city: "Kathmandu", timeZone: .nepal))
        other.insert(FamilyMember(name: "Dai", city: "Sydney", timeZone: try zone("Australia/Sydney")))
        try other.save()
        #expect(model.members.count == 1)
        for _ in 0 ..< 200 where model.members.count != 2 {
            NotificationCenter.default.post(name: .NSPersistentStoreRemoteChange, object: nil)
            await Task.yield()
        }
        #expect(model.members.map(\.name).sorted() == ["Dai", "Kathmandu"])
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

    @Test func offsetsAndTheDaysLineReadAsTheyShould() throws {
        let instant = try TestDates.utc(2026, 12, 18, 12, 0)
        let seoul = try #require(TimeZone(identifier: "Asia/Seoul"))
        let london = try #require(TimeZone(identifier: "Europe/London"))
        #expect(FamilyClocksModel.offset(of: seoul, from: .nepal, at: instant) == "+3:15")
        #expect(FamilyClocksModel.offset(of: london, from: .nepal, at: instant) == "\u{2212}5:45")
        #expect(FamilyClocksModel.offset(of: .nepal, from: .nepal, at: instant) == "+0:00")

        let day = GregorianDate(year: 2026, month: 12, day: 18)
        // 12:00 UTC is 17:45 in Kathmandu.
        let fraction = try #require(FamilyClocksModel.dayFraction(instant, on: day, in: .nepal))
        #expect(abs(fraction - (17.75 / 24)) < 0.0001)
        #expect(FamilyClocksModel.dayFraction(instant.addingTimeInterval(86_400), on: day, in: .nepal) == 1)
        #expect(FamilyClocksModel.dayFraction(instant.addingTimeInterval(-86_400), on: day, in: .nepal) == 0)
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
