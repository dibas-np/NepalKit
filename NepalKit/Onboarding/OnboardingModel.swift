// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore
import Observation

@MainActor
@Observable
final class OnboardingModel {
    static let suggestedCities = ["Australia/Sydney", "Asia/Qatar", "Europe/London", "Asia/Tokyo", "Asia/Dubai", "America/New_York"]
    private static let cityNames = ["Asia/Qatar": "Doha"]

    static func cityName(_ identifier: String) -> String {
        cityNames[identifier] ?? TimeZone(identifier: identifier).map(FamilyClocksModel.city(of:)) ?? identifier
    }

    var digits: DigitScript
    private var initialDigits: DigitScript
    private(set) var chosenCities: Set<String> = []
    var remindsMe = true

    private let settings: DisplaySettingsModel
    private let store: SettingsStore?
    private let family: FamilyClocksModel?
    private let appleCalendar: AppleCalendarModel?
    private let reminders: RemindersModel?

    init(
        settings: DisplaySettingsModel, store: SettingsStore? = nil, family: FamilyClocksModel? = nil,
        appleCalendar: AppleCalendarModel? = nil, reminders: RemindersModel? = nil
    ) {
        self.settings = settings
        self.store = store
        self.family = family
        self.appleCalendar = appleCalendar
        self.reminders = reminders
        digits = settings.digits
        initialDigits = settings.digits
        showCurrentChoices()
    }

    /// The Window menu can reopen the welcome after its choices changed in Settings.
    func showCurrentChoices() {
        digits = settings.digits
        initialDigits = settings.digits
        let known = Set(family?.members.map(\.timeZoneIdentifier) ?? [])
        chosenCities = known.intersection(Self.suggestedCities)
        remindsMe = reminders.map(Self.sendsAny) ?? true
    }

    private static func sendsAny(_ reminders: RemindersModel) -> Bool {
        reminders.remindsHolidays || reminders.remindsFestivals || reminders.remindsBirthdays
    }

    /// Whether to welcome someone. Saved settings mean they've used NepalKit
    /// before, so the welcome is marked done instead.
    static func isNeeded(store: SettingsStore) -> Bool {
        guard !store.onboardingCompleted else { return false }
        guard !store.hasSavedSettings else {
            store.onboardingCompleted = true
            return false
        }
        return true
    }

    var calendarAccess: CalendarAccess { appleCalendar?.access ?? .denied }

    func sample(_ digits: DigitScript, today: BikramSambatDate) -> String {
        today.formatted(Self.settings(for: digits), includesYear: false)
    }

    func isChosen(_ city: String) -> Bool { chosenCities.contains(city) }

    func toggle(_ city: String) {
        if chosenCities.remove(city) == nil { chosenCities.insert(city) }
    }

    func allowCalendar() async {
        await appleCalendar?.requestAccess()
    }

    func finish() async {
        if digits != initialDigits { settings.save(Self.settings(for: digits)) }
        let known = Set(family?.members.map(\.timeZoneIdentifier) ?? [])
        for identifier in Self.suggestedCities where chosenCities.contains(identifier) && !known.contains(identifier) {
            guard let zone = TimeZone(identifier: identifier) else { continue }
            let city = Self.cityName(identifier)
            family?.add(name: city, city: city, timeZone: zone)
        }
        store?.onboardingCompleted = true
        guard let reminders else { return }
        if remindsMe, Self.sendsAny(reminders) {
            await reminders.reschedule(asking: true)
        } else {
            reminders.remindsHolidays = remindsMe
            reminders.remindsFestivals = remindsMe
            reminders.remindsBirthdays = remindsMe
        }
    }

    static func settings(for digits: DigitScript) -> DisplaySettings {
        DisplaySettings(digits: digits, monthNames: digits == .devanagari ? .nepali : .transliterated)
    }
}
