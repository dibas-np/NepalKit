// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore
import Observation

/// The first-run choices: how dates look, whose time to keep, whether to show
/// Apple Calendar events, and whether to send reminders.
@MainActor
@Observable
final class OnboardingModel {
    /// Cities many Nepali families keep time with, by time zone, named as people say them.
    static let suggestedCities = ["Australia/Sydney", "Asia/Qatar", "Europe/London", "Asia/Tokyo", "Asia/Dubai", "America/New_York"]
    private static let cityNames = ["Asia/Qatar": "Doha"]

    static func cityName(_ identifier: String) -> String {
        cityNames[identifier] ?? TimeZone(identifier: identifier).map(FamilyClocksModel.city(of:)) ?? identifier
    }

    var digits: DigitScript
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
    }

    /// Whether this Mac hasn't been through the first-run choices yet.
    static func isNeeded(store: SettingsStore) -> Bool { !store.onboardingCompleted }

    var calendarAccess: CalendarAccess { appleCalendar?.access ?? .denied }

    /// "मंसिर २९" or "Mangsir 29", as each choice would show today.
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

    /// Saves the choices and remembers that they've been made.
    func finish() async {
        settings.save(Self.settings(for: digits))
        let known = Set(family?.members.map(\.timeZoneIdentifier) ?? [])
        for identifier in Self.suggestedCities where chosenCities.contains(identifier) && !known.contains(identifier) {
            guard let zone = TimeZone(identifier: identifier) else { continue }
            let city = Self.cityName(identifier)
            family?.add(name: city, city: city, timeZone: zone)
        }
        store?.onboardingCompleted = true
        if remindsMe {
            await reminders?.reschedule(asking: true)
        } else {
            reminders?.remindsHolidays = false
            reminders?.remindsFestivals = false
            reminders?.remindsBirthdays = false
        }
    }

    /// Devanagari digits go with Nepali month names, Latin with transliterated ones.
    static func settings(for digits: DigitScript) -> DisplaySettings {
        DisplaySettings(digits: digits, monthNames: digits == .devanagari ? .nepali : .transliterated)
    }
}
