// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import Testing
@testable import NepalKit

@MainActor
struct FestivalsModelTests {
    private let scratch = ScratchDefaults()

    /// Opened on 16 December 2026, 1 Poush 2083.
    private func model(store: SettingsStore? = nil) throws -> FestivalsModel {
        FestivalsModel(now: try TestDates.utc(2026, 12, 16, 6, 0), store: store)
    }

    @Test func theListStartsTodayAndRunsInOrder() throws {
        let model = try model()
        let dates = model.upcoming.map(\.date)
        #expect(dates.first.map { $0 >= BikramSambatDate(year: 2083, month: 9, day: 1) } == true)
        #expect(dates == dates.sorted())
        #expect(model.selected == model.upcoming.first)
        #expect(Set(model.upcoming.map(\.id)).count == model.upcoming.count)
    }

    @Test func holidaysShowOnlyPublicHolidays() throws {
        let model = try model()
        model.filter = .holidays
        #expect(!model.shown.isEmpty)
        #expect(model.shown.allSatisfy { $0.isPublicHoliday })
        #expect(model.shown.count < model.upcoming.count)
    }

    @Test func followingIsRememberedAndFilters() throws {
        let store = SettingsStore(defaults: try scratch.make())
        let model = try model(store: store)
        let item = try #require(model.upcoming.first { $0.festival.english.contains("Maghe") })

        model.filter = .following
        #expect(model.shown.isEmpty)
        model.setFollowed(true, item)
        #expect(model.isFollowed(item))
        #expect(model.shown.map(\.followKey) == [item.followKey])
        #expect(try self.model(store: store).isFollowed(item))
        model.setFollowed(false, item)
        #expect(store.followedFestivals.isEmpty)
    }

    @Test func searchMatchesEitherScript() throws {
        let model = try model()
        model.searchText = "maghe"
        #expect(model.shown.map(\.festival.english).contains { $0.contains("Maghe") })
        model.searchText = "माघसङ्क्रान्ति"
        #expect(!model.shown.isEmpty)
        model.searchText = "zzzz"
        #expect(model.shown.isEmpty)
    }

    @Test func theCountdownCountsWholeDays() throws {
        let model = try model()
        let item = try #require(model.upcoming.first { $0.festival.english.contains("Maghe") })
        #expect(model.daysUntil(item) == 30)
        #expect(Strings.countdown(0, digits: .latin) == "Today")
        #expect(Strings.countdown(1, digits: .latin) == "Tomorrow")
        #expect(Strings.countdown(30, digits: .latin) == "in 30 days")
        model.refreshToday(now: try TestDates.utc(2027, 1, 15, 6, 0))
        #expect(model.daysUntil(item) == 0)
    }

    @Test func filtersHaveTitles() {
        #expect(FestivalFilter.allCases.map(\.title) == ["All", "Holidays", "Following"])
        #expect(FestivalFilter.allCases.map(\.id) == FestivalFilter.allCases)
        #expect(GregorianDate(year: 2026, month: 12, day: 31).days(until: GregorianDate(year: 2027, month: 1, day: 2)) == 2)
        #expect(GregorianDate(year: 2026, month: 12, day: 31).days(until: GregorianDate(year: 2026, month: 12, day: 1)) == -30)
        #expect(GregorianDate(year: 2026, month: 2, day: 30).days(until: GregorianDate(year: 2026, month: 3, day: 1)) == nil)
    }
}
