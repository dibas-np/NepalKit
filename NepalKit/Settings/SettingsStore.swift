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
    static let popoverDayCountKey = "popoverDayCount"
    static let lastPopoverDayKey = "lastPopoverDay"
    static let starPromptAnsweredKey = "starPromptAnswered"
    static let lastLaunchedBuildKey = "lastLaunchedBuild"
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

    /// A scratch suite a test sets for the code it runs; nil in the app.
    @TaskLocal static var scratchSuite: String?

    /// What a store opens when it isn't given defaults: the App Group's, or
    /// the scratch suite while a test has set one.
    static var standardDefaults: UserDefaults {
        scratchSuite.flatMap(UserDefaults.init(suiteName:)) ?? AppGroup.defaults
    }

    init(defaults: UserDefaults = SettingsStore.standardDefaults) {
        self.defaults = defaults
    }

    /// Sparkle's mark of a first launch, which every earlier NepalKit left and 2.0
    /// writes only after this move.
    private static let earlierLaunchKey = "SUHasLaunchedBefore"

    static func moveSettings(from old: UserDefaults, to shared: UserDefaults) {
        guard !shared.bool(forKey: movedToSharedKey) else { return }
        for key in sharedKeys where shared.object(forKey: key) == nil {
            if let value = old.object(forKey: key) {
                shared.set(value, forKey: key)
            }
        }
        if old.object(forKey: earlierLaunchKey) != nil {
            shared.set(true, forKey: onboardingCompletedKey)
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

    var calendarShowsFestivals: Bool {
        get { defaults.object(forKey: Self.calendarShowsFestivalsKey) as? Bool ?? true }
        nonmutating set { defaults.set(newValue, forKey: Self.calendarShowsFestivalsKey) }
    }

    var calendarShowsHolidays: Bool {
        get { defaults.object(forKey: Self.calendarShowsHolidaysKey) as? Bool ?? true }
        nonmutating set { defaults.set(newValue, forKey: Self.calendarShowsHolidaysKey) }
    }

    var hiddenCalendarIDs: Set<String> {
        get { Set(defaults.stringArray(forKey: Self.hiddenCalendarIDsKey) ?? []) }
        nonmutating set { defaults.set(newValue.sorted(), forKey: Self.hiddenCalendarIDsKey) }
    }

    var followedFestivals: Set<String> {
        get { Set(defaults.stringArray(forKey: Self.followedFestivalsKey) ?? []) }
        nonmutating set { defaults.set(newValue.sorted(), forKey: Self.followedFestivalsKey) }
    }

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

    var remindsCallWindow: Bool {
        get { defaults.bool(forKey: Self.remindsCallWindowKey) }
        nonmutating set { defaults.set(newValue, forKey: Self.remindsCallWindowKey) }
    }

    var remindsDailyBrief: Bool {
        get { defaults.bool(forKey: Self.remindsDailyBriefKey) }
        nonmutating set { defaults.set(newValue, forKey: Self.remindsDailyBriefKey) }
    }

    var dailyBriefMinute: Int {
        get { defaults.object(forKey: Self.dailyBriefMinuteKey) as? Int ?? 7 * 60 }
        nonmutating set { defaults.set(newValue, forKey: Self.dailyBriefMinuteKey) }
    }

    /// Whether anything has been saved yet, as it has for someone updating
    /// from an earlier NepalKit.
    var hasSavedSettings: Bool {
        Self.sharedKeys.contains { $0 != Self.onboardingCompletedKey && defaults.object(forKey: $0) != nil }
    }

    var popoverDayCount: Int { defaults.integer(forKey: Self.popoverDayCountKey) }

    func countPopoverDay(_ day: String) {
        guard defaults.string(forKey: Self.lastPopoverDayKey) != day else { return }
        defaults.set(day, forKey: Self.lastPopoverDayKey)
        defaults.set(popoverDayCount + 1, forKey: Self.popoverDayCountKey)
    }

    var starPromptAnswered: Bool {
        get { defaults.bool(forKey: Self.starPromptAnsweredKey) }
        nonmutating set { defaults.set(newValue, forKey: Self.starPromptAnsweredKey) }
    }

    var lastLaunchedBuild: String? {
        get { defaults.string(forKey: Self.lastLaunchedBuildKey) }
        nonmutating set { defaults.set(newValue, forKey: Self.lastLaunchedBuildKey) }
    }

    var onboardingCompleted: Bool {
        get { defaults.bool(forKey: Self.onboardingCompletedKey) }
        nonmutating set { defaults.set(newValue, forKey: Self.onboardingCompletedKey) }
    }
}
