// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore
import Testing
@testable import NepalKit

/// What another device saved, arriving through the settings mirror, reaches the models.
@MainActor
struct SyncedSettingsReloadTests {
    private let scratch = ScratchDefaults()

    @Test func modelsTakeSettingsSavedElsewhere() throws {
        let defaults = try scratch.make()
        let store = SettingsStore(defaults: defaults)
        let settings = DisplaySettingsModel(store: store)
        let festivals = FestivalsModel(store: store)
        let reminders = RemindersModel(scheduler: FakeReminderScheduler(), settings: settings, store: store)

        defaults.set("devanagari", forKey: SharedSettings.digitScriptKey)
        defaults.set(["Maghe Sankranti"], forKey: SharedSettings.followedFestivalsKey)
        defaults.set(false, forKey: SharedSettings.remindsHolidaysKey)
        defaults.set(false, forKey: SharedSettings.remindsFestivalsKey)
        defaults.set(false, forKey: SharedSettings.remindsBirthdaysKey)
        settings.reload()
        festivals.reload()
        reminders.reload()

        #expect(settings.settings.digits == .devanagari)
        #expect(festivals.followed == ["Maghe Sankranti"])
        #expect(!reminders.remindsHolidays && !reminders.remindsFestivals && !reminders.remindsBirthdays)
        reminders.reload()
        #expect(!reminders.remindsHolidays, "reloading the same values changes nothing")
    }

    @Test func widgetsRedrawOnlyWhenSyncedDigitsOrNamesChange() throws {
        let defaults = try scratch.make()
        let settings = DisplaySettingsModel(store: SettingsStore(defaults: defaults))
        let redraws = Counter()
        settings.onSave = { redraws.value += 1 }

        settings.reload()
        #expect(redraws.value == 0, "nothing arrived")
        defaults.set(settings.settings.digits == .latin ? "devanagari" : "latin", forKey: SharedSettings.digitScriptKey)
        settings.reload()
        #expect(redraws.value == 1)
        settings.reload()
        #expect(redraws.value == 1, "the same values again")
    }
}

@MainActor
private final class Counter {
    var value = 0
}
