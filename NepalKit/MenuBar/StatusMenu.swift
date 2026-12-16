// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppKit
import NepalKitCore
import SwiftUI

/// The menu bar item's right-click menu.
struct StatusMenu: View {
    @Bindable var menuBar: MenuBarModel
    let settings: DisplaySettingsModel
    let updates: UpdateCheckModel
    let calendarWindow: CalendarWindowModel
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        Group {
            Section {
                Button(Strings.openCalendarLabel) {
                    WindowPresentation.present(open: { openWindow(id: CalendarWindow.id) })
                }
                .keyboardShortcut("o")
                Button(Strings.newEventLabel) {
                    calendarWindow.showsNewEventSheet = true
                    WindowPresentation.present(open: { openWindow(id: CalendarWindow.id) })
                }
                .keyboardShortcut("n")
                .disabled(calendarWindow.personalEvents == nil)
                Button(Strings.openFestivalsLabel) {
                    WindowPresentation.present(open: { openWindow(id: FestivalsWindow.id) })
                }
                Button(Strings.copyTodayLabel) { menuBar.copyToday(settings: settings.settings) }
                    .keyboardShortcut("c")
                Button(Strings.convertADateLabel) {
                    WindowPresentation.present(open: { openWindow(id: ConverterWindow.id) })
                }
                    .keyboardShortcut("d", modifiers: [.command, .option])
            }
            Section {
                Picker(Strings.menuBarLabelStyle, selection: $menuBar.labelStyle) {
                    ForEach(MenuBarLabelStyle.allCases, id: \.self) { style in
                        Text(menuBar.title(for: style, settings: settings.settings)).tag(style)
                    }
                }
                .pickerStyle(.menu)
            }
            Section {
                Button(Strings.checkForUpdatesLabel, action: updates.checkNow)
                Button(Strings.aboutMenuLabel) {
                    WindowPresentation.present(open: { NSApp.orderFrontStandardAboutPanel(nil) })
                }
                Button(Strings.settingsLabel) { WindowPresentation.present(open: { openSettings() }) }
                    .keyboardShortcut(",")
            }
            Section {
                Button(Strings.quitLabel, action: AppTermination.quit)
                    .keyboardShortcut("q")
            }
        }
    }
}
