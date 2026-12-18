// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import NepalKitWatchSupport
import SwiftUI
import WidgetKit

/// Numerals, month names and the evening alerts, for the Watch app.
struct WatchSettingsView: View {
    @AppStorage(WatchSettings.digitsKey, store: WatchSettings.store) private var digits = DisplaySettings.watch.digits.rawValue
    @AppStorage(WatchSettings.monthNamesKey, store: WatchSettings.store) private var monthNames = DisplaySettings.watch.monthNames.rawValue
    @AppStorage(WatchSettings.remindersKey, store: WatchSettings.store) private var reminders = true

    var body: some View {
        Form {
            Picker(WatchDayCopy.numeralsLabel, selection: $digits) {
                Text(WatchDayCopy.devanagari).tag(DigitScript.devanagari.rawValue)
                Text(WatchDayCopy.latin).tag(DigitScript.latin.rawValue)
            }
            Picker(WatchDayCopy.monthNamesLabel, selection: $monthNames) {
                Text(WatchDayCopy.nepaliNames).tag(MonthNameStyle.nepali.rawValue)
                Text(WatchDayCopy.englishNames).tag(MonthNameStyle.transliterated.rawValue)
            }
            Section {
                Toggle(WatchDayCopy.eveningRemindersLabel, isOn: $reminders)
            } footer: {
                Text(WatchDayCopy.settingsFootnote)
            }
        }
        .navigationTitle(WatchDayCopy.settingsTitle)
        .onChange(of: reminders) {
            Task { await WatchReminderScheduler.reschedule() }
        }
        .onChange(of: digits) { WidgetCenter.shared.reloadAllTimelines() }
        .onChange(of: monthNames) { WidgetCenter.shared.reloadAllTimelines() }
    }
}

#Preview("Settings") { WatchSettingsView() }
