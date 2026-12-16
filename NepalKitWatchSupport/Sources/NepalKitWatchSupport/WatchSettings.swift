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
        DisplaySettings(
            digits: DigitScript(rawValue: defaults.string(forKey: SharedSettings.digitScriptKey) ?? "") ?? DisplaySettings.watch.digits,
            monthNames: MonthNameStyle(rawValue: defaults.string(forKey: SharedSettings.monthNameStyleKey) ?? "")
                ?? DisplaySettings.watch.monthNames
        )
    }

    /// Whether the Watch reminds the evening before a new month or a public holiday.
    public static func remindsMonthsAndHolidays(in defaults: UserDefaults) -> Bool {
        defaults.object(forKey: SharedSettings.remindsHolidaysKey) as? Bool ?? true
    }
}
