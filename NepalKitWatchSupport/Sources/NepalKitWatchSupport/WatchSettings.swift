// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore

/// The Watch app's settings, under the Mac's keys so iCloud can carry them
/// between the two once settings sync is on. They live in the App Group, so
/// the complications, which run in their own process, read them too.
public enum WatchSettings {
    public static let digitsKey = SharedSettings.digitScriptKey
    public static let monthNamesKey = SharedSettings.monthNameStyleKey
    public static let remindersKey = SharedSettings.remindsHolidaysKey

    /// Where the app saves them and the complications read them.
    public static var store: UserDefaults { AppGroup.defaults }

    /// Digits and names as the app last saved them, for the complications.
    public static var current: DisplaySettings { display(in: store) }

    static let movedKey = "watchSettingsMovedToGroup"

    /// Copies settings saved before they moved to the App Group, once. A
    /// setting already in the group is kept.
    public static func moveSettings(from old: UserDefaults, to shared: UserDefaults) {
        guard !shared.bool(forKey: movedKey) else { return }
        for key in SettingsMirror.keys + [SettingsMirror.lastSyncedKey] where shared.object(forKey: key) == nil {
            if let value = old.object(forKey: key) { shared.set(value, forKey: key) }
        }
        shared.set(true, forKey: movedKey)
    }

    /// Digits and names, Devanagari and Nepali until changed.
    public static func display(in defaults: UserDefaults) -> DisplaySettings {
        display(digits: defaults.string(forKey: digitsKey) ?? "", monthNames: defaults.string(forKey: monthNamesKey) ?? "")
    }

    /// The same, from the stored raw values a view observes.
    public static func display(digits: String, monthNames: String) -> DisplaySettings {
        DisplaySettings(
            digits: DigitScript(rawValue: digits) ?? DisplaySettings.watch.digits,
            monthNames: MonthNameStyle(rawValue: monthNames) ?? DisplaySettings.watch.monthNames
        )
    }

    /// Keeps these settings in step with the Mac through iCloud, in builds
    /// signed for it. `reload` runs after the Mac's values arrive.
    @MainActor
    public static func startSync(reload: @escaping @MainActor () -> Void) {
        guard CloudSync.isEnabled() else { return }
        SettingsMirror.start(local: store, reload: reload)
    }

    /// Whether the Watch reminds the evening before a new month or a public holiday.
    public static func remindsMonthsAndHolidays(in defaults: UserDefaults) -> Bool {
        defaults.object(forKey: SharedSettings.remindsHolidaysKey) as? Bool ?? true
    }
}
