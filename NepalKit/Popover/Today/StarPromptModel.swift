// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import Observation

/// Asks once for a GitHub star, after the popover has been opened on enough different days.
@MainActor
@Observable
final class StarPromptModel {
    static let daysNeeded = 7

    private(set) var isDue = false

    private let store: SettingsStore
    private let isFirstLaunchOfBuild: Bool

    init(store: SettingsStore, build: String) {
        self.store = store
        isFirstLaunchOfBuild = store.lastLaunchedBuild != build
        store.lastLaunchedBuild = build
    }

    func popoverOpened(now: Date = .now, timeZone: TimeZone = .current) {
        guard !store.starPromptAnswered, let day = GregorianDate.today(now: now, timeZone: timeZone) else { return }
        store.countPopoverDay("\(day.year)-\(day.month)-\(day.day)")
        isDue = store.popoverDayCount >= Self.daysNeeded && !isFirstLaunchOfBuild
    }

    func answer() {
        store.starPromptAnswered = true
        isDue = false
    }
}
