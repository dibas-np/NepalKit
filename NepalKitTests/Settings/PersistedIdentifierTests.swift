// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import Testing
import NepalKitCore
@testable import NepalKit

@MainActor
struct PersistedIdentifierTests {
    private let scratch = ScratchDefaults()

    @Test func storedDisplaySettingsReadThroughTheLiteralKeysAndRawValues() throws {
        let defaults = try scratch.make()
        defaults.set("devanagari", forKey: "digitScript")
        defaults.set("nepali", forKey: "monthNameStyle")

        #expect(SettingsStore(defaults: defaults).settings == DisplaySettings(digits: .devanagari, monthNames: .nepali))

        defaults.set("latin", forKey: "digitScript")
        defaults.set("transliterated", forKey: "monthNameStyle")

        #expect(SettingsStore(defaults: defaults).settings == DisplaySettings(digits: .latin, monthNames: .transliterated))
    }

    @Test func savedDisplaySettingsUseTheLiteralKeysAndRawValues() throws {
        let defaults = try scratch.make()

        SettingsStore(defaults: defaults).save(DisplaySettings(digits: .devanagari, monthNames: .nepali))

        #expect(defaults.string(forKey: "digitScript") == "devanagari")
        #expect(defaults.string(forKey: "monthNameStyle") == "nepali")
    }

    @Test func storedMenuBarFormatReadsThroughTheLiteralKeys() throws {
        let defaults = try scratch.make()
        defaults.set(true, forKey: "menuBarShowsWeekday")
        defaults.set(true, forKey: "menuBarShowsYear")
        defaults.set(true, forKey: "menuBarShowsTime")
        defaults.set(true, forKey: "menuBarUsesTwentyFourHourClock")
        defaults.set(true, forKey: "menuBarShowsSeconds")

        #expect(SettingsStore(defaults: defaults).menuBarFormat == MenuBarFormat(
            showsWeekday: true, showsYear: true, showsTime: true, usesTwentyFourHourClock: true, showsSeconds: true
        ))
    }

    @Test func savedMenuBarFormatUsesTheLiteralKeys() throws {
        let defaults = try scratch.make()

        SettingsStore(defaults: defaults).save(MenuBarFormat(showsWeekday: true, showsTime: true, showsSeconds: true))

        #expect(defaults.object(forKey: "menuBarShowsWeekday") as? Bool == true)
        #expect(defaults.object(forKey: "menuBarShowsYear") as? Bool == false)
        #expect(defaults.object(forKey: "menuBarShowsTime") as? Bool == true)
        #expect(defaults.object(forKey: "menuBarUsesTwentyFourHourClock") as? Bool == false)
        #expect(defaults.object(forKey: "menuBarShowsSeconds") as? Bool == true)
    }

    @Test func theLabelStyleAndMoonUseTheLiteralKeysAndRawValues() throws {
        let defaults = try scratch.make()
        #expect(SettingsStore(defaults: defaults).menuBarFormat.style == .date)
        defaults.set("dayOnly", forKey: "menuBarLabelStyle")
        defaults.set(true, forKey: "menuBarShowsMoonPhase")
        #expect(SettingsStore(defaults: defaults).menuBarFormat == MenuBarFormat(style: .dayOnly, showsMoonPhase: true))

        SettingsStore(defaults: defaults).save(MenuBarFormat(style: .compact))
        #expect(defaults.string(forKey: "menuBarLabelStyle") == "compact")
        #expect(defaults.object(forKey: "menuBarShowsMoonPhase") as? Bool == false)
        #expect(MenuBarLabelStyle.allCases.map(\.rawValue) == ["date", "dayAndTime", "compact", "dayOnly"])
    }

    @Test func timeReferenceUsesTheLiteralKeyAndRawValues() throws {
        let defaults = try scratch.make()
        defaults.set("local", forKey: "timeReference")
        #expect(SettingsStore(defaults: defaults).timeReference == .local)
        defaults.set("nepal", forKey: "timeReference")
        #expect(SettingsStore(defaults: defaults).timeReference == .nepal)

        SettingsStore(defaults: defaults).save(TimeReference.local)
        #expect(defaults.string(forKey: "timeReference") == "local")
    }

    @Test func newDayStartUsesTheLiteralKeyAndRawValues() throws {
        let defaults = try scratch.make()
        #expect(SettingsStore(defaults: defaults).newDayStart == .midnight)
        defaults.set("sunrise", forKey: "newDayStart")
        #expect(SettingsStore(defaults: defaults).newDayStart == .sunrise)

        SettingsStore(defaults: defaults).save(NewDayStart.midnight)
        #expect(defaults.string(forKey: "newDayStart") == "midnight")
        #expect(NewDayStart.allCases.map(\.rawValue) == ["midnight", "sunrise"])
    }

    @Test func calendarFiltersAreOnUntilTurnedOffAndUseTheLiteralKeys() throws {
        let defaults = try scratch.make()
        let store = SettingsStore(defaults: defaults)
        #expect(store.calendarShowsFestivals && store.calendarShowsHolidays)

        store.calendarShowsFestivals = false
        store.calendarShowsHolidays = false
        #expect(defaults.object(forKey: "calendarShowsFestivals") as? Bool == false)
        #expect(defaults.object(forKey: "calendarShowsHolidays") as? Bool == false)
        #expect(!SettingsStore(defaults: defaults).calendarShowsFestivals)
    }

    @Test func loginItemConfiguredFlagUsesTheLiteralKey() throws {
        let defaults = try scratch.make()
        defaults.set(true, forKey: "loginItemConfigured")
        let service = LoginItemModelTests.MockService()

        LoginItemModel(service: service, defaults: defaults).ensureDefaultOn()

        #expect(service.registerCalls == 0)
    }
}
