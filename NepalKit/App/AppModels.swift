// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppIntents
import AppKit
import CoreSpotlight
import NepalKitCore
import NepalKitStore
import WidgetKit

/// Every model the app's scenes and its menu bar item share, made once at launch.
@MainActor
final class AppModels {
    let settings = DisplaySettingsModel()
    let menuBar: MenuBarModel
    let clock: ClockModel
    let converter: ConverterModel
    let monthGrid: MonthGridModel
    let appleCalendar = AppleCalendarModel(source: EventKitCalendarSource(), store: SettingsStore())
    let family: FamilyClocksModel?
    let calendarWindow: CalendarWindowModel
    let festivals: FestivalsModel
    let reminders: RemindersModel
    let converterWindow: ConverterModel
    let dateMath: DateMathModel
    let onboarding: OnboardingModel
    let loginItem = LoginItemModel()
    let updates = UpdateCheckModel(service: SparkleUpdateService())
    let metadataCache = DeferredAppMetadata()

    init() {
        let zone = settings.timeReference.timeZone
        menuBar = MenuBarModel(store: SettingsStore(), timeZone: zone)
        clock = ClockModel(timeReference: settings.timeReference)
        converter = ConverterModel(timeZone: zone)
        monthGrid = MonthGridModel(timeZone: zone)
        let localStore = try? LocalStore.container()
        family = localStore.map { FamilyClocksModel(container: $0) }
        calendarWindow = CalendarWindowModel(
            grid: MonthGridModel(timeZone: zone), store: SettingsStore(), appleCalendar: appleCalendar,
            personalEvents: localStore.map { PersonalEventsModel(container: $0) }
        )
        festivals = FestivalsModel(timeZone: zone, store: SettingsStore())
        reminders = RemindersModel(
            scheduler: UserNotificationScheduler(), settings: settings, store: SettingsStore(),
            personalEvents: calendarWindow.personalEvents, festivals: festivals, family: family
        )
        converterWindow = ConverterModel(timeZone: zone)
        dateMath = DateMathModel(timeZone: zone)
        onboarding = OnboardingModel(
            settings: settings, store: SettingsStore(), family: family, appleCalendar: appleCalendar, reminders: reminders
        )
    }

    /// Starts what runs for the app's lifetime: the time zone follow, login item,
    /// updates, reminders and the menu bar item.
    func start() {
        settings.observeTimeReference { [weak menuBar, weak clock, weak monthGrid, weak calendarWindow] reference in
            menuBar?.setTimeZone(reference.timeZone)
            clock?.setTimeReference(reference)
            monthGrid?.setTimeZone(reference.timeZone, now: .now)
            calendarWindow?.grid.setTimeZone(reference.timeZone, now: .now)
        }
        settings.onSave = { WidgetCenter.shared.reloadAllTimelines() }
        loginItem.ensureDefaultOn()
        updates.start()
        Task { await reminders.keepScheduled() }
        FollowFestivalIntent.festivals = festivals
        Task { await Self.refreshFestivalsDaily() }
        Task { [settings] in await Self.keepDockDated { settings.timeZone } }
        startSettingsSync()
        AppDelegate.statusItem = StatusItemController(
            menuBar: menuBar, settings: settings, updates: updates, clock: clock, converter: converter, monthGrid: monthGrid,
            appleCalendar: appleCalendar, calendarWindow: calendarWindow, family: family
        )
    }

    /// Keeps Siri's festival names and Spotlight's festivals to the ones ahead,
    /// refreshed after each Nepal midnight, since the app runs for weeks.
    private static func refreshFestivalsDaily() async {
        while !Task.isCancelled {
            NepalKitShortcuts.updateAppShortcutParameters()
            try? await CSSearchableIndex.default().indexAppEntities(FestivalEntity.upcoming())
            guard let midnight = TimeZone.nepal.nextMidnight(after: .now) else { return }
            try? await Task.sleep(for: .seconds(midnight.timeIntervalSinceNow + 60))
        }
    }

    /// Mirrors digits, month names, followed festivals and reminder switches
    /// through iCloud, once the app is signed for it (SettingsMirror).
    private func startSettingsSync() {
        guard SettingsMirror.isEnabled() else { return }
        let mirror = SettingsMirror(local: AppGroup.defaults, cloud: NSUbiquitousKeyValueStore.default)
        NSUbiquitousKeyValueStore.default.synchronize()
        if mirror.pull() { reloadSyncedSettings() }
        mirror.push()
        Task { [weak self] in
            for await note in NotificationCenter.default.notifications(named: NSUbiquitousKeyValueStore.didChangeExternallyNotification) {
                let keys = note.userInfo?[NSUbiquitousKeyValueStoreChangedKeysKey] as? [String]
                if mirror.pull(keys) { self?.reloadSyncedSettings() }
            }
        }
        Task {
            for await _ in NotificationCenter.default.notifications(named: UserDefaults.didChangeNotification) {
                mirror.push()
            }
        }
    }

    private func reloadSyncedSettings() {
        settings.reload()
        festivals.reload()
        reminders.reload()
    }

    /// Keeps the Dock icon on today's date, redrawn after each midnight in `timeZone()`.
    private static func keepDockDated(timeZone: @escaping @MainActor () -> TimeZone) async {
        while !Task.isCancelled {
            let zone = timeZone()
            if let face = DockTile.face(now: .now, timeZone: zone) {
                NSApp.dockTile.contentView = NSImageView(image: DockTile.image(month: face.month, day: face.day))
                NSApp.dockTile.display()
            }
            guard let midnight = zone.nextMidnight(after: .now) else { return }
            try? await Task.sleep(for: .seconds(midnight.timeIntervalSinceNow + 1))
        }
    }
}
