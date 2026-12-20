// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore

/// The settings the widgets read from the App Group, under the keys the app writes.
public enum SharedSettings {
    public static let digitScriptKey = "digitScript"
    public static let monthNameStyleKey = "monthNameStyle"
    public static let timeReferenceKey = "timeReference"
    public static let followedFestivalsKey = "followedFestivals"
    public static let remindsHolidaysKey = "remindsHolidays"
    public static let remindsFestivalsKey = "remindsFestivals"
    public static let remindsBirthdaysKey = "remindsBirthdays"
    /// The time reference value for "my time zone"; anything else is Nepal Time.
    public static let localTimeReference = "local"

    public static func display(in defaults: UserDefaults = AppGroup.defaults) -> DisplaySettings {
        DisplaySettings(
            digits: DigitScript(rawValue: defaults.string(forKey: digitScriptKey) ?? "") ?? .latin,
            monthNames: MonthNameStyle(rawValue: defaults.string(forKey: monthNameStyleKey) ?? "") ?? .transliterated
        )
    }

    /// The zone "today" follows: Nepal Time unless the person chose their own.
    public static func timeZone(in defaults: UserDefaults = AppGroup.defaults, local: TimeZone = .autoupdatingCurrent) -> TimeZone {
        defaults.string(forKey: timeReferenceKey) == localTimeReference ? local : .nepal
    }
}
