// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import SwiftData
import Testing
@testable import NepalKitStore

@MainActor
struct PersonalEventTests {
    private let poush6 = BikramSambatDate(year: 2083, month: 9, day: 6)

    private func tithi(_ paksha: Paksha, _ day: Int) throws -> Tithi {
        try #require(Tithi(paksha: paksha, day: day))
    }

    @Test func aOneOffEventHasOnlyItsOwnDate() {
        let event = PersonalEvent(title: "Exam", date: poush6)
        #expect(event.nextDates(from: BikramSambatDate(year: 2083, month: 1, day: 1), count: 3) == [poush6])
        #expect(event.nextDates(from: BikramSambatDate(year: 2083, month: 9, day: 7), count: 3).isEmpty)
    }

    @Test func aYearlyDateKeepsItsDayOrTheMonthsLast() {
        let event = PersonalEvent(title: "Anniversary", date: poush6, repeats: .yearlyOnDate)
        #expect(event.nextDates(from: poush6, count: 2) == [poush6, BikramSambatDate(year: 2084, month: 9, day: 6)])
        let lastDay = PersonalEvent(title: "Long month", date: BikramSambatDate(year: 2083, month: 3, day: 32), repeats: .yearlyOnDate)
        let next = lastDay.nextDates(from: BikramSambatDate(year: 2084, month: 1, day: 1), count: 1)
        #expect(next.count == 1)
        #expect(next.first.map { $0.year == 2084 && $0.month == 3 } == true)
    }

    @Test func aTithiBirthdayMovesWithTheMoon() throws {
        let tithi = try tithi(.shukla, 10)
        let lunarDay = try #require(LunarDay(month: 6, tithi: tithi))
        let event = PersonalEvent(
            title: "Hajurba", date: BikramSambatDate(year: 2050, month: 6, day: 20), repeats: .yearlyOnTithi, lunarDay: lunarDay
        )
        let dates = event.nextDates(from: BikramSambatDate(year: 2083, month: 1, day: 1), count: 2)
        #expect(dates.first == BikramSambatDate(year: 2083, month: 7, day: 4))
        #expect(dates.count == 2)
        #expect(event.lunarDay == lunarDay)
    }

    @Test func aTithiEventWithoutALunarDayTakesItsStartsTithi() {
        let event = PersonalEvent(title: "Purnima", date: BikramSambatDate(year: 2083, month: 1, day: 18), repeats: .monthlyOnTithi)
        let dates = event.nextDates(from: BikramSambatDate(year: 2083, month: 1, day: 18), count: 3)
        #expect(dates.count == 3)
        #expect(dates.compactMap { DayPanchang($0)?.tithi.number }.allSatisfy { $0 == 15 || $0 == 14 })
    }

    @Test func editsWriteThroughToTheStoredFields() throws {
        let event = PersonalEvent(title: "Puja", date: poush6)
        event.date = BikramSambatDate(year: 2083, month: 10, day: 2)
        event.repeats = .monthlyOnTithi
        event.lunarDay = LunarDay(month: 10, tithi: try tithi(.krishna, 8))
        #expect((event.year, event.month, event.day) == (2083, 10, 2))
        #expect(event.repeatRule == "monthlyOnTithi")
        #expect(event.tithiNumber == 23 && event.lunarMonth == 10)
        event.lunarDay = nil
        event.repeatRule = "unknown"
        #expect(event.lunarDay == nil && event.repeats == .never)
        #expect(EventRepeat.allCases.filter(\.followsTheMoon) == [.yearlyOnTithi, .monthlyOnTithi])
    }

    @Test func noDatesAreAskedForOrPastTheRange() {
        let event = PersonalEvent(title: "Far", date: BikramSambatDate(year: 2090, month: 1, day: 1), repeats: .yearlyOnDate)
        #expect(event.nextDates(from: poush6, count: 3).isEmpty)
        #expect(PersonalEvent(title: "None", date: poush6).nextDates(from: poush6, count: 0).isEmpty)
        #expect(PersonalEvent(title: "Beyond", date: BikramSambatDate(year: 2090, month: 1, day: 1)).nextDates(from: poush6, count: 1).isEmpty)
    }

    @Test func eventsAndPeopleSaveAndFetchInTheStore() throws {
        let container = try LocalStore.container(inMemory: true)
        let context = container.mainContext
        context.insert(PersonalEvent(title: "Hajurba", date: poush6, repeats: .yearlyOnTithi))
        context.insert(FamilyMember(name: "Dai", city: "Sydney", timeZone: try #require(TimeZone(identifier: "Australia/Sydney"))))
        try context.save()
        #expect(try context.fetch(FetchDescriptor<PersonalEvent>()).map(\.title) == ["Hajurba"])
        let member = try #require(try context.fetch(FetchDescriptor<FamilyMember>()).first)
        #expect(member.timeZone.identifier == "Australia/Sydney")
        member.timeZoneIdentifier = "Not/AZone"
        #expect(member.timeZone == .nepal)
    }

    @Test func theStoreLivesInTheGroupContainerWhenItCanBeWritten() throws {
        let scratch = FileManager.default.temporaryDirectory.appending(path: "NepalKitStoreTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: scratch) }
        let group = scratch.appending(path: "group", directoryHint: .isDirectory)
        let fallback = scratch.appending(path: "support", directoryHint: .isDirectory)
        #expect(try LocalStore.storeURL(groupContainer: group, fallback: fallback) == group.appending(path: "NepalKit.store"))
        let unwritable = URL(filePath: "/System/NepalKitStoreTests", directoryHint: .isDirectory)
        let local = try LocalStore.storeURL(groupContainer: unwritable, fallback: fallback)
        #expect(local == fallback.appending(path: "NepalKit/NepalKit.store"))
        #expect(try LocalStore.storeURL(groupContainer: nil, fallback: fallback) == local)

        let container = try LocalStore.container(at: local)
        container.mainContext.insert(PersonalEvent(title: "Saved", date: poush6))
        try container.mainContext.save()
        let reopened = try LocalStore.container(at: local)
        #expect(try reopened.mainContext.fetch(FetchDescriptor<PersonalEvent>()).map(\.title) == ["Saved"])
    }

    @Test func theGroupIsTheTeamPrefixedOneOnTheMac() {
        #expect(AppGroup.identifier == "CA89X9954L.com.dibas.NepalKit")
    }
}
