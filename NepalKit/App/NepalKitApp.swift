// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppKit
import AppIntents
import NepalKitCore
import NepalKitStore
import SwiftUI

@main
struct NepalKitApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var settingsModel: DisplaySettingsModel
    @State private var menuBarModel: MenuBarModel
    @State private var clockModel: ClockModel
    @State private var converterModel: ConverterModel
    @State private var monthGridModel: MonthGridModel
    @State private var calendarWindowModel: CalendarWindowModel
    @State private var festivalsModel: FestivalsModel
    @State private var appleCalendarModel: AppleCalendarModel
    @State private var remindersModel: RemindersModel
    @State private var familyModel: FamilyClocksModel?
    @State private var converterWindowModel: ConverterModel
    @State private var dateMathModel: DateMathModel
    @State private var loginItemModel: LoginItemModel
    @State private var updateCheckModel: UpdateCheckModel
    @State private var metadataCache = DeferredAppMetadata()

    init() {
        SettingsStore.moveSettings(from: .standard, to: AppGroup.defaults)
        NepalKitShortcuts.updateAppShortcutParameters()
        let settings = DisplaySettingsModel()
        let reference = settings.timeReference
        let menuBar = MenuBarModel(store: SettingsStore(), timeZone: reference.timeZone)
        let clock = ClockModel(timeReference: reference)
        let monthGrid = MonthGridModel(timeZone: reference.timeZone)
        let appleCalendar = AppleCalendarModel(source: EventKitCalendarSource(), store: SettingsStore())
        let localStore = try? LocalStore.container()
        let family = localStore.map { FamilyClocksModel(container: $0) }
        _familyModel = State(initialValue: family)
        let calendarWindow = CalendarWindowModel(
            grid: MonthGridModel(timeZone: reference.timeZone), store: SettingsStore(), appleCalendar: appleCalendar,
            personalEvents: localStore.map { PersonalEventsModel(container: $0) }
        )
        let converter = ConverterModel(timeZone: reference.timeZone)
        let festivals = FestivalsModel(timeZone: reference.timeZone, store: SettingsStore())
        _converterWindowModel = State(initialValue: ConverterModel(timeZone: reference.timeZone))
        _dateMathModel = State(initialValue: DateMathModel(timeZone: reference.timeZone))
        _festivalsModel = State(initialValue: festivals)
        let reminders = RemindersModel(
            scheduler: UserNotificationScheduler(), settings: settings, store: SettingsStore(),
            personalEvents: calendarWindow.personalEvents, festivals: festivals, family: family
        )
        _remindersModel = State(initialValue: reminders)
        Task { await reminders.keepScheduled() }
        _appleCalendarModel = State(initialValue: appleCalendar)
        _converterModel = State(initialValue: converter)
        settings.observeTimeReference { [weak menuBar, weak clock, weak monthGrid, weak calendarWindow] reference in
            menuBar?.setTimeZone(reference.timeZone)
            clock?.setTimeReference(reference)
            monthGrid?.setTimeZone(reference.timeZone, now: .now)
            calendarWindow?.grid.setTimeZone(reference.timeZone, now: .now)
        }
        _settingsModel = State(initialValue: settings)
        _menuBarModel = State(initialValue: menuBar)
        _clockModel = State(initialValue: clock)
        _monthGridModel = State(initialValue: monthGrid)
        _calendarWindowModel = State(initialValue: calendarWindow)
        let login = LoginItemModel()
        login.ensureDefaultOn()
        _loginItemModel = State(initialValue: login)
        let updates = UpdateCheckModel(service: SparkleUpdateService())
        updates.start()
        _updateCheckModel = State(initialValue: updates)
        AppDelegate.statusItem = StatusItemController(
            menuBar: menuBar, settings: settings, updates: updates,
            clock: clock, converter: converter, monthGrid: monthGrid, appleCalendar: appleCalendar, calendarWindow: calendarWindow,
            family: family
        )
    }

    var body: some Scene {
        Window(Strings.calendarWindowTitle, id: CalendarWindow.id) {
            CalendarWindow(model: calendarWindowModel, settings: settingsModel)
        }
        .handlesExternalEvents(matching: [AppLink.calendarHost])
        .defaultSize(width: 1100, height: 720)
        .defaultLaunchBehavior(.suppressed)
        .restorationBehavior(.disabled)
        Window(Strings.converterWindowTitle, id: ConverterWindow.id) {
            ConverterWindow(converter: converterWindowModel, dateMath: dateMathModel, settings: settingsModel,
                            appleCalendar: appleCalendarModel)
        }
        .windowResizability(.contentSize)
        .defaultLaunchBehavior(.suppressed)
        .restorationBehavior(.disabled)
        Window(Strings.festivalsWindowTitle, id: FestivalsWindow.id) {
            FestivalsWindow(model: festivalsModel, settings: settingsModel, appleCalendar: appleCalendarModel)
        }
        .defaultSize(width: 900, height: 600)
        .defaultLaunchBehavior(.suppressed)
        .restorationBehavior(.disabled)
        .commands {
            CommandGroup(replacing: .appTermination) {
                Button(Strings.quitLabel, action: AppTermination.quit)
                    .keyboardShortcut("q")
            }
        }
        Settings {
            SettingsView(
                settings: settingsModel,
                reminders: remindersModel,
                family: familyModel,
                loginItem: loginItemModel,
                updates: updateCheckModel,
                menuBar: menuBarModel,
                calendarWindow: calendarWindowModel,
                metadataCache: metadataCache,
                dataset: AppData.dataset
            )
        }
    }
}
