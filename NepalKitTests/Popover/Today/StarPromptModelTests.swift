// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import Testing
@testable import NepalKit

@MainActor
struct StarPromptModelTests {
    private let scratch = ScratchDefaults()

    private func open(_ model: StarPromptModel, onDays days: ClosedRange<Int>, times: Int = 1) throws {
        for day in days {
            for hour in 0 ..< times {
                model.popoverOpened(now: try TestDates.utc(2026, 12, day, 5 + hour, 0), timeZone: .gmt)
            }
        }
    }

    /// A store whose build has been launched before.
    private func store() throws -> SettingsStore {
        let store = SettingsStore(defaults: try scratch.make())
        store.lastLaunchedBuild = "20"
        return store
    }

    @Test func itAsksOnTheSeventhDifferentDayNotTheSeventhOpening() throws {
        let store = try store()
        let model = StarPromptModel(store: store, build: "20")
        try open(model, onDays: 1 ... 6, times: 4)
        #expect(!model.isDue && store.popoverDayCount == 6)
        try open(model, onDays: 7 ... 7)
        #expect(model.isDue)
    }

    @Test func daysWithoutTheAppDoNotCount() throws {
        let store = try store()
        let model = StarPromptModel(store: store, build: "20")
        try open(model, onDays: 1 ... 2)
        try open(model, onDays: 28 ... 28)
        #expect(!model.isDue && store.popoverDayCount == 3)
    }

    @Test func theCountOutlivesTheApp() throws {
        let store = try store()
        try open(StarPromptModel(store: store, build: "20"), onDays: 1 ... 6)
        let relaunched = StarPromptModel(store: store, build: "20")
        #expect(!relaunched.isDue)
        try open(relaunched, onDays: 7 ... 7)
        #expect(relaunched.isDue)
    }

    @Test func itWaitsOutTheFirstLaunchOfANewBuild() throws {
        let store = try store()
        let updated = StarPromptModel(store: store, build: "21")
        try open(updated, onDays: 1 ... 9)
        #expect(!updated.isDue && store.popoverDayCount == 9)
        let next = StarPromptModel(store: store, build: "21")
        try open(next, onDays: 9 ... 9)
        #expect(next.isDue)
    }

    @Test func eitherAnswerHidesItForGood() throws {
        let store = try store()
        let model = StarPromptModel(store: store, build: "20")
        try open(model, onDays: 1 ... 7)
        model.answer()
        #expect(!model.isDue)
        try open(model, onDays: 8 ... 20)
        #expect(!model.isDue)
        let later = StarPromptModel(store: store, build: "20")
        try open(later, onDays: 21 ... 21)
        #expect(!later.isDue)
    }

    @Test func anUpdateOrAFailedCheckComesFirst() {
        let service = FakeUpdateService()
        let updates = UpdateCheckModel(service: service)
        #expect(!updates.wantsAttention)
        service.onOutcome?(.upToDate)
        #expect(!updates.wantsAttention)
        service.onReminder?(true)
        #expect(updates.wantsAttention)
        service.onReminder?(false)
        service.onOutcome?(.updateAvailable)
        #expect(updates.wantsAttention)
        service.onOutcome?(.failed(reason: "Offline"))
        #expect(updates.wantsAttention)
    }
}
