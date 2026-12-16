// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore

/// The Watch app's settings, under the Mac's keys so iCloud can carry them
/// between the two once settings sync is on. They reach the app, not the
/// complications: those run in their own process, and the Watch has no App Group.
public enum WatchSettings {
    public static let digitsKey = SharedSettings.digitScriptKey
    public static let monthNamesKey = SharedSettings.monthNameStyleKey
    public static let remindersKey = SharedSettings.remindsHolidaysKey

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
        SettingsMirror.start(local: .standard, reload: reload)
    }

    /// Whether the Watch reminds the evening before a new month or a public holiday.
    public static func remindsMonthsAndHolidays(in defaults: UserDefaults) -> Bool {
        defaults.object(forKey: SharedSettings.remindsHolidaysKey) as? Bool ?? true
    }
}
