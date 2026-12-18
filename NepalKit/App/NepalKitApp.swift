// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppKit
import NepalKitCore
import NepalKitStore
import SwiftUI

@main
struct NepalKitApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var models: AppModels

    init() {
        SettingsStore.moveSettings(from: .standard, to: AppGroup.defaults)
        let models = AppModels()
        models.start()
        _models = State(initialValue: models)
    }

    var body: some Scene {
        Window(Strings.calendarWindowTitle, id: CalendarWindow.id) {
            CalendarWindow(model: models.calendarWindow, settings: models.settings)
        }
        .handlesExternalEvents(matching: [AppLink.calendarHost])
        .defaultSize(width: 1100, height: 720)
        .defaultLaunchBehavior(.suppressed)
        .restorationBehavior(.disabled)
        Window(Strings.welcomeWindowTitle, id: OnboardingWindow.id) {
            OnboardingWindow(model: models.onboarding, today: models.monthGrid.today ?? BikramSambatDate(year: 2083, month: 1, day: 1))
        }
        .windowResizability(.contentSize)
        .defaultLaunchBehavior(OnboardingModel.isNeeded(store: SettingsStore()) ? .presented : .suppressed)
        .restorationBehavior(.disabled)
        Window(Strings.converterWindowTitle, id: ConverterWindow.id) {
            ConverterWindow(converter: models.converterWindow, dateMath: models.dateMath, settings: models.settings,
                            appleCalendar: models.appleCalendar)
        }
        .handlesExternalEvents(matching: [AppLink.converterHost])
        .windowResizability(.contentSize)
        .defaultLaunchBehavior(.suppressed)
        .restorationBehavior(.disabled)
        Window(Strings.festivalsWindowTitle, id: FestivalsWindow.id) {
            FestivalsWindow(model: models.festivals, settings: models.settings, appleCalendar: models.appleCalendar)
        }
        .defaultSize(width: 900, height: 600)
        .defaultLaunchBehavior(.suppressed)
        .restorationBehavior(.disabled)
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button(Strings.aboutMenuLabel, action: AboutPanel.show)
            }
            CommandGroup(replacing: .appSettings) {
                SettingsMenuItem()
            }
            CommandGroup(replacing: .appTermination) {
                Button(Strings.quitLabel, action: AppTermination.quit)
                    .keyboardShortcut("q")
            }
        }
        // An ordinary window, not a Settings scene, so it can have System Settings'
        // title bar: back and forward beside the page's title.
        Window(Strings.settingsWindowTitle, id: SettingsView.id) {
            SettingsView(
                settings: models.settings,
                reminders: models.reminders,
                family: models.family,
                loginItem: models.loginItem,
                updates: models.updates,
                menuBar: models.menuBar,
                calendarWindow: models.calendarWindow,
                metadataCache: models.metadataCache,
                dataset: AppData.dataset
            )
        }
        .windowToolbarStyle(.unified)
        .windowResizability(.contentMinSize)
        .defaultSize(width: 900, height: 680)
        .defaultLaunchBehavior(.suppressed)
        .restorationBehavior(.disabled)
    }
}

/// Settings… in the app menu, with ⌘, as every Mac app has it.
private struct SettingsMenuItem: View {
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Button(Strings.settingsLabel) { WindowPresentation.present { openWindow(id: SettingsView.id) } }
            .keyboardShortcut(",")
    }
}
