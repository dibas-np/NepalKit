// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import Testing
import NepalKitCore
@testable import NepalKit

struct SettingsStoreTests {
    private let scratch = ScratchDefaults()

    private func freshStore() throws -> (SettingsStore, UserDefaults) {
        let defaults = try scratch.make()
        return (SettingsStore(defaults: defaults), defaults)
    }

    @Test func defaultsWhenNothingStored() throws {
        let (store, _) = try freshStore()

        #expect(store.settings == DisplaySettings(digits: .latin, monthNames: .transliterated))
    }

    @Test func saveLoadRoundTrip() throws {
        let (store, _) = try freshStore()
        let settings = DisplaySettings(digits: .devanagari, monthNames: .nepali)

        store.save(settings)

        #expect(store.settings == settings)
    }

    @Test func settingsSurviveAcrossInstances() throws {
        let (_, defaults) = try freshStore()
        SettingsStore(defaults: defaults).save(
            DisplaySettings(digits: .devanagari, monthNames: .transliterated)
        )

        #expect(
            SettingsStore(defaults: defaults).settings
                == DisplaySettings(digits: .devanagari, monthNames: .transliterated)
        )
    }

    @Test func corruptValuesFallBackToDefaults() throws {
        let (store, defaults) = try freshStore()
        defaults.set("klingon", forKey: SettingsStore.digitScriptKey)
        defaults.set("", forKey: SettingsStore.monthNameStyleKey)

        #expect(store.settings == DisplaySettings(digits: .latin, monthNames: .transliterated))
    }
    @Test func menuBarFormatDefaultsToStandard() throws {
        let (store, _) = try freshStore()

        #expect(store.menuBarFormat == .standard)
    }

    @Test(arguments: [
        MenuBarFormat(showsWeekday: true, showsYear: true, showsTime: true, usesTwentyFourHourClock: true, showsSeconds: true),
        MenuBarFormat(showsYear: true, showsTime: true),
        MenuBarFormat(showsWeekday: true, usesTwentyFourHourClock: true),
        .standard,
    ])
    func menuBarFormatRoundTrip(format: MenuBarFormat) throws {
        let (store, defaults) = try freshStore()
        store.save(MenuBarFormat(showsWeekday: true, showsYear: true, showsTime: true, usesTwentyFourHourClock: true, showsSeconds: true))

        store.save(format)

        #expect(SettingsStore(defaults: defaults).menuBarFormat == format)
    }

    @Test func menuBarFormatIsIndependentOfDisplaySettings() throws {
        let (store, _) = try freshStore()
        store.save(MenuBarFormat(showsTime: true))

        store.save(DisplaySettings(digits: .devanagari, monthNames: .nepali))

        #expect(store.menuBarFormat == MenuBarFormat(showsTime: true))
    }

    @Test func settingsMoveToTheSharedDefaultsOnceWithoutOverwriting() throws {
        let old = try scratch.make()
        let shared = try scratch.make()
        old.set("devanagari", forKey: SettingsStore.digitScriptKey)
        old.set("nepali", forKey: SettingsStore.monthNameStyleKey)
        old.set(false, forKey: SettingsStore.calendarShowsHolidaysKey)
        shared.set("transliterated", forKey: SettingsStore.monthNameStyleKey)

        SettingsStore.moveSettings(from: old, to: shared)

        let store = SettingsStore(defaults: shared)
        #expect(store.settings == DisplaySettings(digits: .devanagari, monthNames: .transliterated))
        #expect(!store.calendarShowsHolidays)

        old.set("latin", forKey: SettingsStore.digitScriptKey)
        SettingsStore.moveSettings(from: old, to: shared)
        #expect(SettingsStore(defaults: shared).settings.digits == .devanagari)
        #expect(SettingsStore.sharedKeys.count == Set(SettingsStore.sharedKeys).count)
    }

    @Test @MainActor func anEarlierVersionWithNoChangedSettingsStillCountsAsWelcomed() throws {
        let earlier = try scratch.make()
        earlier.set(true, forKey: "SUHasLaunchedBefore")
        let shared = try scratch.make()
        SettingsStore.moveSettings(from: earlier, to: shared)
        #expect(!OnboardingModel.isNeeded(store: SettingsStore(defaults: shared)))

        let fresh = try scratch.make()
        SettingsStore.moveSettings(from: try scratch.make(), to: fresh)
        #expect(OnboardingModel.isNeeded(store: SettingsStore(defaults: fresh)))
    }
}
