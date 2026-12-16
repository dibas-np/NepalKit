// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore

nonisolated struct SettingsStore {
    static let digitScriptKey = SharedSettings.digitScriptKey
    static let monthNameStyleKey = SharedSettings.monthNameStyleKey
    static let menuBarShowsWeekdayKey = "menuBarShowsWeekday"
    static let menuBarShowsYearKey = "menuBarShowsYear"
    static let menuBarShowsTimeKey = "menuBarShowsTime"
    static let menuBarUsesTwentyFourHourClockKey = "menuBarUsesTwentyFourHourClock"
    static let menuBarShowsSecondsKey = "menuBarShowsSeconds"
    static let timeReferenceKey = SharedSettings.timeReferenceKey
    static let menuBarLabelStyleKey = "menuBarLabelStyle"
    static let menuBarShowsMoonPhaseKey = "menuBarShowsMoonPhase"
    static let menuBarShowsCalendarIconKey = "menuBarShowsCalendarIcon"
    static let newDayStartKey = "newDayStart"
    static let calendarShowsFestivalsKey = "calendarShowsFestivals"
    static let calendarShowsHolidaysKey = "calendarShowsHolidays"
    static let hiddenCalendarIDsKey = "hiddenCalendarIDs"
    static let followedFestivalsKey = SharedSettings.followedFestivalsKey
    static let greetingFromKey = "greetingFrom"
    static let remindsHolidaysKey = SharedSettings.remindsHolidaysKey
    static let remindsFestivalsKey = SharedSettings.remindsFestivalsKey
    static let remindsBirthdaysKey = SharedSettings.remindsBirthdaysKey
    static let remindsCallWindowKey = "remindsCallWindow"
    static let remindsDailyBriefKey = "remindsDailyBrief"
    static let dailyBriefMinuteKey = "dailyBriefMinute"
    static let onboardingCompletedKey = "onboardingCompleted"
    /// The defaults SwiftUI's `@AppStorage` reads, the same App Group defaults.
    static var sharedDefaults: UserDefaults { AppGroup.defaults }

    private static let movedToSharedKey = "settingsMovedToAppGroup"
    static let sharedKeys = [
        digitScriptKey, monthNameStyleKey, menuBarShowsWeekdayKey, menuBarShowsYearKey, menuBarShowsTimeKey,
        menuBarUsesTwentyFourHourClockKey, menuBarShowsSecondsKey, timeReferenceKey, menuBarLabelStyleKey,
        menuBarShowsMoonPhaseKey, menuBarShowsCalendarIconKey, newDayStartKey, calendarShowsFestivalsKey, calendarShowsHolidaysKey,
        hiddenCalendarIDsKey, followedFestivalsKey, greetingFromKey, remindsHolidaysKey, remindsFestivalsKey,
        remindsBirthdaysKey, remindsCallWindowKey, remindsDailyBriefKey, dailyBriefMinuteKey, onboardingCompletedKey,
    ]

    private let defaults: UserDefaults

    /// Settings live in the App Group's defaults, where the widgets can read them.
    init(defaults: UserDefaults = AppGroup.defaults) {
        self.defaults = defaults
    }

    /// Copies settings saved before they moved to the App Group, once. A
    /// setting already in the shared defaults is kept.
    static func moveSettings(from old: UserDefaults, to shared: UserDefaults) {
        guard !shared.bool(forKey: movedToSharedKey) else { return }
        for key in sharedKeys where shared.object(forKey: key) == nil {
            if let value = old.object(forKey: key) {
                shared.set(value, forKey: key)
            }
        }
        shared.set(true, forKey: movedToSharedKey)
    }

    var settings: DisplaySettings {
        let digits = DigitScript(rawValue: defaults.string(forKey: Self.digitScriptKey) ?? "") ?? .latin
        let monthNames = MonthNameStyle(rawValue: defaults.string(forKey: Self.monthNameStyleKey) ?? "") ?? .transliterated
        return DisplaySettings(digits: digits, monthNames: monthNames)
    }

    func save(_ settings: DisplaySettings) {
        defaults.set(settings.digits.rawValue, forKey: Self.digitScriptKey)
        defaults.set(settings.monthNames.rawValue, forKey: Self.monthNameStyleKey)
    }

    var timeReference: TimeReference {
        TimeReference(rawValue: defaults.string(forKey: Self.timeReferenceKey) ?? "") ?? .nepal
    }

    func save(_ reference: TimeReference) {
        defaults.set(reference.rawValue, forKey: Self.timeReferenceKey)
    }

    var menuBarFormat: MenuBarFormat {
        MenuBarFormat(
            style: MenuBarLabelStyle(rawValue: defaults.string(forKey: Self.menuBarLabelStyleKey) ?? "") ?? .date,
            showsMoonPhase: defaults.bool(forKey: Self.menuBarShowsMoonPhaseKey),
            showsCalendarIcon: defaults.bool(forKey: Self.menuBarShowsCalendarIconKey),
            showsWeekday: defaults.bool(forKey: Self.menuBarShowsWeekdayKey),
            showsYear: defaults.bool(forKey: Self.menuBarShowsYearKey),
            showsTime: defaults.bool(forKey: Self.menuBarShowsTimeKey),
            usesTwentyFourHourClock: defaults.bool(forKey: Self.menuBarUsesTwentyFourHourClockKey),
            showsSeconds: defaults.bool(forKey: Self.menuBarShowsSecondsKey)
        )
    }

    func save(_ format: MenuBarFormat) {
        defaults.set(format.style.rawValue, forKey: Self.menuBarLabelStyleKey)
        defaults.set(format.showsMoonPhase, forKey: Self.menuBarShowsMoonPhaseKey)
        defaults.set(format.showsCalendarIcon, forKey: Self.menuBarShowsCalendarIconKey)
        defaults.set(format.showsWeekday, forKey: Self.menuBarShowsWeekdayKey)
        defaults.set(format.showsYear, forKey: Self.menuBarShowsYearKey)
        defaults.set(format.showsTime, forKey: Self.menuBarShowsTimeKey)
        defaults.set(format.usesTwentyFourHourClock, forKey: Self.menuBarUsesTwentyFourHourClockKey)
        defaults.set(format.showsSeconds, forKey: Self.menuBarShowsSecondsKey)
    }

    var newDayStart: NewDayStart {
        NewDayStart(rawValue: defaults.string(forKey: Self.newDayStartKey) ?? "") ?? .midnight
    }

    func save(_ start: NewDayStart) {
        defaults.set(start.rawValue, forKey: Self.newDayStartKey)
    }

    /// Whether the calendar window shows festivals; on until turned off.
    var calendarShowsFestivals: Bool {
        get { defaults.object(forKey: Self.calendarShowsFestivalsKey) as? Bool ?? true }
        nonmutating set { defaults.set(newValue, forKey: Self.calendarShowsFestivalsKey) }
    }

    /// Whether the calendar window shows public holidays; on until turned off.
    var calendarShowsHolidays: Bool {
        get { defaults.object(forKey: Self.calendarShowsHolidaysKey) as? Bool ?? true }
        nonmutating set { defaults.set(newValue, forKey: Self.calendarShowsHolidaysKey) }
    }

    /// The Apple calendars the person turned off in the calendar window.
    var hiddenCalendarIDs: Set<String> {
        get { Set(defaults.stringArray(forKey: Self.hiddenCalendarIDsKey) ?? []) }
        nonmutating set { defaults.set(newValue.sorted(), forKey: Self.hiddenCalendarIDsKey) }
    }

    /// The festivals the person follows, by English name.
    var followedFestivals: Set<String> {
        get { Set(defaults.stringArray(forKey: Self.followedFestivalsKey) ?? []) }
        nonmutating set { defaults.set(newValue.sorted(), forKey: Self.followedFestivalsKey) }
    }

    /// Reminders of public holidays, festivals and birthdays: each on until turned off.
    var remindsHolidays: Bool {
        get { defaults.object(forKey: Self.remindsHolidaysKey) as? Bool ?? true }
        nonmutating set { defaults.set(newValue, forKey: Self.remindsHolidaysKey) }
    }

    var remindsFestivals: Bool {
        get { defaults.object(forKey: Self.remindsFestivalsKey) as? Bool ?? true }
        nonmutating set { defaults.set(newValue, forKey: Self.remindsFestivalsKey) }
    }

    var remindsBirthdays: Bool {
        get { defaults.object(forKey: Self.remindsBirthdaysKey) as? Bool ?? true }
        nonmutating set { defaults.set(newValue, forKey: Self.remindsBirthdaysKey) }
    }

    /// A reminder at the start of the day's best time to call family: off until turned on.
    var remindsCallWindow: Bool {
        get { defaults.bool(forKey: Self.remindsCallWindowKey) }
        nonmutating set { defaults.set(newValue, forKey: Self.remindsCallWindowKey) }
    }

    /// A morning notification with the day's brief: off until turned on.
    var remindsDailyBrief: Bool {
        get { defaults.bool(forKey: Self.remindsDailyBriefKey) }
        nonmutating set { defaults.set(newValue, forKey: Self.remindsDailyBriefKey) }
    }

    /// When the brief comes, in minutes after midnight: 7 AM until changed.
    var dailyBriefMinute: Int {
        get { defaults.object(forKey: Self.dailyBriefMinuteKey) as? Int ?? 7 * 60 }
        nonmutating set { defaults.set(newValue, forKey: Self.dailyBriefMinuteKey) }
    }

    var onboardingCompleted: Bool {
        get { defaults.bool(forKey: Self.onboardingCompletedKey) }
        nonmutating set { defaults.set(newValue, forKey: Self.onboardingCompletedKey) }
    }
}
