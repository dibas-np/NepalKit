// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppKit
import Foundation
import Testing
import NepalKitCore
@testable import NepalKit

struct TimeTickIntervalTests {
    @Test func minuteTickWaitsForTheNextMinuteBoundary() throws {
        let interval = MenuBarModel.timeTickInterval(after: try TestDates.utc(2026, 9, 27, 5, 12, 7), showsSeconds: false)
        #expect(interval == 53)
    }

    @Test func onABoundaryTheTickWaitsAWholePeriod() throws {
        let boundary = try TestDates.utc(2026, 9, 27, 5, 12, 0)
        #expect(MenuBarModel.timeTickInterval(after: boundary, showsSeconds: false) == 60)
        #expect(MenuBarModel.timeTickInterval(after: boundary, showsSeconds: true) == 1)
    }

    @Test func secondTickWaitsForTheNextSecondBoundary() throws {
        let quarterPast = try TestDates.utc(2026, 9, 27, 5, 12, 7).addingTimeInterval(0.25)
        #expect(MenuBarModel.timeTickInterval(after: quarterPast, showsSeconds: true) == 0.75)
    }

    @Test func instantsBeforeTheReferenceDateStillAlign() {
        let interval = MenuBarModel.timeTickInterval(after: Date(timeIntervalSinceReferenceDate: -30_010), showsSeconds: false)
        #expect(interval == 10)
    }
}

@MainActor
struct MenuBarFormatModelTests {
    private static let latin = DisplaySettings(digits: .latin, monthNames: .transliterated)
    private static let everything = MenuBarFormat(showsWeekday: true, showsYear: true, showsTime: true)

    private let scratch = ScratchDefaults()

    private func freshStore() throws -> (SettingsStore, UserDefaults) {
        let defaults = try scratch.make()
        return (SettingsStore(defaults: defaults), defaults)
    }

    private func fixedModel(store: SettingsStore? = nil) throws -> MenuBarModel {
        MenuBarModel(now: try TestDates.utc(2026, 9, 27, 12, 0), refreshes: false, schedulesMidnightFire: false, store: store)
    }

    private func refreshingModel(store: SettingsStore? = nil) throws -> MenuBarModel {
        MenuBarModel(
            now: try TestDates.utc(2026, 9, 27, 12, 0),
            schedulesMidnightFire: false,
            store: store,
            workspaceNotifications: RecordingCenter(),
            systemNotifications: RecordingCenter()
        )
    }

    @Test func withoutAStoreTheTitleIsUnchanged() throws {
        let model = try fixedModel()
        #expect(model.format == .standard)
        #expect(model.title(settings: Self.latin) == "11 Ashoj")
    }

    @Test func savingAFormatChangesTheTitleAtOnce() throws {
        let model = try fixedModel()

        model.save(Self.everything)

        #expect(model.title(settings: Self.latin) == "Sun 11 Ashoj 2083 5:45")
        #expect(model.title(settings: DisplaySettings(digits: .devanagari, monthNames: .nepali)) == "आइत ११ असोज २०८३ ५:४५")
    }

    @Test func bindingTargetsEditOnePartEach() throws {
        let model = try fixedModel()

        model.showsWeekday = true
        #expect(model.title(settings: Self.latin) == "Sun 11 Ashoj")
        model.showsYear = true
        model.showsTime = true
        model.usesTwentyFourHourClock = true
        #expect(model.title(settings: Self.latin) == "Sun 11 Ashoj 2083 17:45")
        model.showsSeconds = true
        #expect(model.title(settings: Self.latin) == "Sun 11 Ashoj 2083 17:45:00")
        #expect([model.showsWeekday, model.showsYear, model.showsTime, model.usesTwentyFourHourClock, model.showsSeconds] == [true, true, true, true, true])
        model.showsTime = false
        #expect(model.title(settings: Self.latin) == "Sun 11 Ashoj 2083")
    }

    @Test func updateMarkerStillPrefixesTheWholeTitle() throws {
        let model = try fixedModel()
        model.save(Self.everything)

        #expect(model.title(settings: Self.latin, updateAvailable: true) == "! Sun 11 Ashoj 2083 5:45")
    }

    @Test func beyondTheRangeTheMarkerReplacesTheTimeToo() throws {
        let model = MenuBarModel(now: try TestDates.utc(2028, 7, 25, 0, 0), refreshes: false, schedulesMidnightFire: false)
        model.save(Self.everything)

        #expect(model.title(settings: Self.latin) == Strings.menuBarBeyondRange)
        #expect(model.spokenTitle(settings: Self.latin).contains("calendar data ends"))
    }

    @Test func spokenTitleCarriesTheChosenPartsPronounceably() throws {
        let model = try fixedModel()
        model.save(MenuBarFormat(showsWeekday: true, showsTime: true, usesTwentyFourHourClock: true))
        let devanagari = DisplaySettings(digits: .devanagari, monthNames: .transliterated)

        #expect(model.spokenTitle(settings: devanagari) == "NepalKit, Sunday, 11 Ashoj 2083, 17:45")
        #expect(model.spokenTitle(settings: devanagari, updateAvailable: true) == "NepalKit, update available, Sunday, 11 Ashoj 2083, 17:45")
    }

    @Test func formatPersistsAndIsReadBackByTheNextModel() throws {
        let (store, defaults) = try freshStore()
        let model = try fixedModel(store: store)

        model.showsWeekday = true
        model.showsTime = true
        model.showsSeconds = true

        let expected = MenuBarFormat(showsWeekday: true, showsTime: true, showsSeconds: true)
        #expect(SettingsStore(defaults: defaults).menuBarFormat == expected)
        #expect(try fixedModel(store: SettingsStore(defaults: defaults)).format == expected)
    }

    @Test func timeTickRunsOnlyWhileTheTimeIsShown() throws {
        let model = try refreshingModel()
        #expect(!model.isTickingForTime)

        model.showsTime = true
        #expect(model.isTickingForTime)
        model.showsSeconds = true
        #expect(model.isTickingForTime)
        model.showsTime = false
        #expect(!model.isTickingForTime)
    }

    @Test func aStoredTimeFormatTicksFromLaunch() throws {
        let (store, _) = try freshStore()
        store.save(MenuBarFormat(showsTime: true))

        #expect(try refreshingModel(store: store).isTickingForTime)
    }

    @Test func aModelThatDoesNotRefreshNeverTicks() throws {
        let model = try fixedModel()
        model.showsTime = true

        #expect(!model.isTickingForTime)
        #expect(model.now == (try TestDates.utc(2026, 9, 27, 12, 0)))
    }

    @Test func savingRereadsTheClockSoTheTimeIsNotStale() throws {
        let stale = try TestDates.utc(2026, 9, 27, 12, 0)
        let model = try refreshingModel()

        model.showsTime = true

        #expect(model.now > stale)
    }

    @Test func clockDiscontinuityKeepsTheTickRunning() throws {
        let model = try refreshingModel()
        model.showsTime = true

        model.refreshAfterClockDiscontinuity()

        #expect(model.isTickingForTime)
    }

    @Test func timeStylesTickWithoutTheTimeSetting() throws {
        let model = try refreshingModel()
        model.labelStyle = .dayAndTime
        #expect(model.isTickingForTime)
        model.labelStyle = .dayOnly
        #expect(!model.isTickingForTime)
        model.labelStyle = .compact
        #expect(model.isTickingForTime)
    }

    @Test func theStyleAndMoonPersist() throws {
        let (store, _) = try freshStore()
        let model = try fixedModel(store: store)
        model.labelStyle = .compact
        model.showsMoonPhase = true
        #expect(store.menuBarFormat.style == .compact)
        #expect(store.menuBarFormat.showsMoonPhase)
        #expect(try fixedModel(store: store).format == model.format)
    }

    @Test func theMoonShowsOnlyWhenTurnedOnAndIsSpoken() throws {
        let model = try fixedModel()
        let settings = DisplaySettings(digits: .latin, monthNames: .transliterated)
        #expect(model.moonPhase() == nil)
        let plain = model.spokenTitle(settings: settings)

        model.showsMoonPhase = true
        let tithi = try #require(DayPanchang(BikramSambatDate(year: 2083, month: 6, day: 11))?.tithi)
        #expect(model.moonPhase() == MoonPhaseGlyph.symbol(for: tithi))
        #expect(model.spokenTitle(settings: settings) == plain.replacing("11 Ashoj 2083", with: "11 Ashoj 2083, \(tithi.fullName(style: .transliterated))"))
    }

    @Test func theIconTakesTheMoonsPlace() throws {
        let (store, _) = try freshStore()
        let model = try fixedModel(store: store)
        model.showsMoonPhase = true
        model.showsCalendarIcon = true
        #expect(!model.showsMoonPhase, "one image: the icon replaces the moon")
        #expect(model.moonPhase() == nil)
        #expect(store.menuBarFormat.showsCalendarIcon && !store.menuBarFormat.showsMoonPhase)
        model.showsMoonPhase = true
        #expect(!model.showsCalendarIcon)
        model.showsMoonPhase = false
        #expect(!model.showsCalendarIcon && !model.showsMoonPhase)
    }

    @Test func besideTheDateIsOneChoice() throws {
        let (store, _) = try freshStore()
        let model = try fixedModel(store: store)
        #expect(model.besideDate == .none)
        model.besideDate = .moonPhase
        #expect(model.showsMoonPhase && !model.showsCalendarIcon && model.besideDate == .moonPhase)
        model.besideDate = .appIcon
        #expect(model.showsCalendarIcon && !model.showsMoonPhase && store.menuBarFormat.showsCalendarIcon)
        model.besideDate = .none
        #expect(!model.showsCalendarIcon && !model.showsMoonPhase)
        #expect(MenuBarBesideDate.allCases.count == 3)
    }

    @Test func thePickerPreviewsEachStyleOnToday() throws {
        let model = try fixedModel()
        let settings = DisplaySettings(digits: .latin, monthNames: .transliterated)
        #expect(MenuBarLabelStyle.allCases.map { model.title(for: $0, settings: settings) }
            == ["11 Ashoj", "11 · 5:45", "11/06 · NPT 5:45", "11"])
        #expect(model.labelStyle == .date)
    }

    @Test func copyTodayPutsTheFullDateOnThePasteboard() throws {
        let pasteboard = NSPasteboard(name: NSPasteboard.Name("NepalKitTests-\(UUID().uuidString)"))
        defer { pasteboard.releaseGlobally() }
        let model = try fixedModel()
        model.copyToday(settings: DisplaySettings(digits: .devanagari, monthNames: .nepali), to: pasteboard)
        let copied = try #require(pasteboard.string(forType: .string))
        let today = try #require(BikramSambatDate.today(now: try TestDates.utc(2026, 9, 27, 12, 0), timeZone: .nepal))
        #expect(copied == today.formatted(DisplaySettings(digits: .devanagari, monthNames: .nepali)))
    }
}
