// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppIntents
import AppKit
import CoreSpotlight
import NepalKitCore
import NepalKitStore
import os
import WidgetKit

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
    private var dockDating: Task<Void, Never>?
    let festivals: FestivalsModel
    let reminders: RemindersModel
    let converterWindow: ConverterModel
    let dateMath: DateMathModel
    let onboarding: OnboardingModel
    let loginItem = LoginItemModel()
    let updates = UpdateCheckModel(service: SparkleUpdateService())
    let metadataCache = DeferredAppMetadata()

    init() {
        let launch = Performance.signposter.beginInterval("Make models")
        defer { Performance.signposter.endInterval("Make models", launch) }
        let zone = settings.timeReference.timeZone
        menuBar = MenuBarModel(store: SettingsStore(), timeZone: zone)
        clock = ClockModel(timeReference: settings.timeReference)
        converter = ConverterModel(timeZone: zone)
        monthGrid = MonthGridModel(timeZone: zone)
        let localStore = Performance.measure("Open store") { try? LocalStore.container() }
        family = localStore.map { FamilyClocksModel(container: $0) }
        calendarWindow = CalendarWindowModel(
            grid: MonthGridModel(timeZone: zone), store: SettingsStore(), appleCalendar: appleCalendar,
            personalEvents: localStore.map { PersonalEventsModel(container: $0) },
            ask: AskModel(timeZone: { SettingsStore().timeReference.timeZone }),
            paper: PaperImportModel(reader: VisionPaperReader(), timeZone: { SettingsStore().timeReference.timeZone })
        )
        festivals = FestivalsModel(timeZone: zone, store: SettingsStore())
        reminders = RemindersModel(
            scheduler: UserNotificationScheduler(), settings: settings, store: SettingsStore(),
            personalEvents: calendarWindow.personalEvents, festivals: festivals, family: family, appleCalendar: appleCalendar
        )
        converterWindow = ConverterModel(timeZone: zone)
        dateMath = DateMathModel(timeZone: zone)
        onboarding = OnboardingModel(
            settings: settings, store: SettingsStore(), family: family, appleCalendar: appleCalendar, reminders: reminders
        )
    }

    func start() {
        settings.observeTimeReference { [weak self, weak menuBar, weak clock, weak monthGrid, weak calendarWindow] reference in
            self?.keepDockDated(in: reference.timeZone)
            menuBar?.setTimeZone(reference.timeZone)
            clock?.setTimeReference(reference)
            monthGrid?.setTimeZone(reference.timeZone, now: .now)
            calendarWindow?.grid.setTimeZone(reference.timeZone, now: .now)
        }
        settings.onSave = { WidgetCenter.shared.reloadAllTimelines() }
        loginItem.ensureDefaultOn()
        updates.start()
        Task { await reminders.keepScheduled() }
        Task { await appleCalendar.watchChanges() }
        if let personal = calendarWindow.personalEvents {
            let copies = AppleCalendarCopies(appleCalendar: appleCalendar, personalEvents: personal, settings: settings)
            Task { await copies.keepSynced() }
        }
        FollowFestivalIntent.festivals = festivals
        Task { await Self.refreshFestivalsDaily() }
        keepDockDated(in: settings.timeZone)
        startSettingsSync()
        AppDelegate.statusItem = StatusItemController(
            menuBar: menuBar, settings: settings, updates: updates, clock: clock, converter: converter, monthGrid: monthGrid,
            appleCalendar: appleCalendar, calendarWindow: calendarWindow, family: family,
            starPrompt: StarPromptModel(store: SettingsStore(), build: AppMetadata().buildNumber)
        )
    }

    private static let spotlightLog = Logger(subsystem: Performance.subsystem, category: "Spotlight")

    private static func refreshFestivalsDaily() async {
        while !Task.isCancelled {
            NepalKitShortcuts.updateAppShortcutParameters()
            do {
                try await CSSearchableIndex.default().indexAppEntities(FestivalEntity.upcoming())
            } catch {
                Self.spotlightLog.error("Spotlight couldn't index festivals: \(error, privacy: .public)")
            }
            guard let midnight = TimeZone.nepal.nextMidnight(after: .now) else { return }
            try? await Task.sleep(for: .seconds(midnight.timeIntervalSinceNow + 60))
        }
    }

    private func startSettingsSync() {
        guard CloudSync.isEnabled() else { return }
        SettingsMirror.start(local: AppGroup.defaults) { [weak self] in self?.reloadSyncedSettings() }
    }

    private func reloadSyncedSettings() {
        settings.reload()
        festivals.reload()
        reminders.reload()
    }

    private func keepDockDated(in zone: TimeZone) {
        dockDating?.cancel()
        dockDating = Task { await Self.keepDockDated(in: zone) }
    }

    private static func keepDockDated(in zone: TimeZone) async {
        while !Task.isCancelled {
            if let face = DockTile.face(now: .now, timeZone: zone, in: AppData.dataset) {
                NSApp.dockTile.contentView = NSImageView(image: DockTile.image(month: face.month, day: face.day))
                NSApp.dockTile.display()
            }
            guard let midnight = zone.nextMidnight(after: .now) else { return }
            try? await Task.sleep(for: .seconds(midnight.timeIntervalSinceNow + 1))
        }
    }
}
