// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore
import Testing
@testable import NepalKit

@MainActor
struct OnboardingModelTests {
    private let scratch = ScratchDefaults()
    private let mangsir29 = BikramSambatDate(year: 2083, month: 8, day: 29)

    @Test func theChoicesAreSavedAndRemembered() async throws {
        let store = SettingsStore(defaults: try scratch.make())
        let settings = DisplaySettingsModel(store: store)
        let family = FamilyClocksModel(container: try LocalStore.container(inMemory: true))
        let scheduler = FakeReminderScheduler()
        let reminders = RemindersModel(scheduler: scheduler, settings: settings, store: store)
        let model = OnboardingModel(settings: settings, store: store, family: family, reminders: reminders)
        #expect(OnboardingModel.isNeeded(store: store))

        model.digits = .devanagari
        model.toggle("Australia/Sydney")
        model.toggle("Asia/Qatar")
        model.toggle("Europe/London")
        model.toggle("Europe/London")
        await model.finish()

        #expect(settings.settings == DisplaySettings(digits: .devanagari, monthNames: .nepali))
        #expect(family.members.map(\.city) == ["Sydney", "Doha"])
        #expect(!OnboardingModel.isNeeded(store: store))
        #expect(scheduler.asked == 1)
        await model.finish()
        #expect(family.members.count == 2)
        #expect(OnboardingModel.cityName("Asia/Tokyo") == "Tokyo")
        #expect(OnboardingModel.cityName("Not/AZone") == "Not/AZone")
    }

    @Test func someoneUpdatingWithSavedSettingsIsNotWelcomedAgain() throws {
        let store = SettingsStore(defaults: try scratch.make())
        store.save(DisplaySettings(digits: .latin, monthNames: .nepali))

        #expect(!OnboardingModel.isNeeded(store: store))
        #expect(store.onboardingCompleted)
    }

    @Test func finishingWithoutChangingDigitsKeepsAMixedChoice() async throws {
        let store = SettingsStore(defaults: try scratch.make())
        let mixed = DisplaySettings(digits: .latin, monthNames: .nepali)
        store.save(mixed)
        let settings = DisplaySettingsModel(store: store)
        let model = OnboardingModel(settings: settings, store: store)

        await model.finish()

        #expect(settings.settings == mixed)
        #expect(store.settings == mixed)
    }

    @Test func turningRemindersDownTurnsThemOff() async throws {
        let store = SettingsStore(defaults: try scratch.make())
        let settings = DisplaySettingsModel(store: store)
        let scheduler = FakeReminderScheduler()
        let reminders = RemindersModel(scheduler: scheduler, settings: settings, store: store)
        let model = OnboardingModel(settings: settings, store: store, reminders: reminders)
        model.remindsMe = false
        await model.finish()
        #expect(!store.remindsHolidays && !store.remindsFestivals && !store.remindsBirthdays)
    }

    @Test func reopeningShowsWhatSettingsSayNow() async throws {
        let store = SettingsStore(defaults: try scratch.make())
        let settings = DisplaySettingsModel(store: store)
        let family = FamilyClocksModel(container: try LocalStore.container(inMemory: true))
        let reminders = RemindersModel(scheduler: FakeReminderScheduler(), settings: settings, store: store)
        let model = OnboardingModel(settings: settings, store: store, family: family, reminders: reminders)
        model.toggle("Asia/Tokyo")
        await model.finish()
        #expect(model.isInFamily("Asia/Tokyo"))

        let mixed = DisplaySettings(digits: .devanagari, monthNames: .transliterated)
        settings.save(mixed)
        family.delete(try #require(family.members.first))
        reminders.remindsHolidays = false
        reminders.remindsBirthdays = false
        #expect(!model.isInFamily("Asia/Tokyo"))
        model.showCurrentChoices()
        #expect(model.digits == .devanagari && !model.isChosen("Asia/Tokyo") && model.remindsMe)

        await model.finish()
        #expect(settings.settings == mixed && family.members.isEmpty)
        #expect(!store.remindsHolidays && store.remindsFestivals && !store.remindsBirthdays)
    }

    @Test func turningRemindersBackOnTurnsAllThreeOn() async throws {
        let store = SettingsStore(defaults: try scratch.make())
        store.remindsHolidays = false
        store.remindsFestivals = false
        store.remindsBirthdays = false
        let settings = DisplaySettingsModel(store: store)
        let reminders = RemindersModel(scheduler: FakeReminderScheduler(), settings: settings, store: store)
        let model = OnboardingModel(settings: settings, store: store, reminders: reminders)
        #expect(!model.remindsMe)

        model.remindsMe = true
        await model.finish()
        #expect(store.remindsHolidays && store.remindsFestivals && store.remindsBirthdays)
    }

    @Test func eachDateStyleShowsTodayAsItWouldLook() async throws {
        let source = FakeCalendarSource(access: .notDetermined)
        let model = OnboardingModel(
            settings: DisplaySettingsModel(store: SettingsStore(defaults: try scratch.make())),
            appleCalendar: AppleCalendarModel(source: source)
        )
        #expect(model.sample(.devanagari, today: mangsir29) == "२९ मंसिर")
        #expect(model.sample(.latin, today: mangsir29) == "29 Mangsir")
        #expect(model.calendarAccess == .notDetermined)
        await model.allowCalendar()
        #expect(model.calendarAccess == .fullAccess)
        #expect(OnboardingModel(settings: DisplaySettingsModel(store: SettingsStore(defaults: try scratch.make()))).calendarAccess == .denied)
        #expect(OnboardingModel.suggestedCities.allSatisfy { TimeZone(identifier: $0) != nil })
    }
}
