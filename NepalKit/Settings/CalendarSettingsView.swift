// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import SwiftUI

struct CalendarSettingsView: View {
    @Bindable var calendarWindow: CalendarWindowModel
    var reminders: RemindersModel?

    var body: some View {
        Form {
            Section {
                Toggle(isOn: $calendarWindow.showsFestivals) {
                    Text(Strings.festivalsLabel)
                    Text(Strings.festivalsShownDetail)
                }
                .accessibilityLabel(Strings.festivalsLabel)
                Toggle(isOn: $calendarWindow.showsHolidays) {
                    Text(Strings.publicHolidaysLabel)
                    Text(Strings.holidaysShownDetail)
                }
                .accessibilityLabel(Strings.publicHolidaysLabel)
            } header: {
                Text(Strings.showInCalendarSection)
            } footer: {
                Text(Strings.calendarSwitchesFootnote).font(.footnote).foregroundStyle(.secondary)
            }

            if let reminders {
                RemindersSection(reminders: reminders)
            }
        }
    }
}

private struct RemindersSection: View {
    @Bindable var reminders: RemindersModel
    @Environment(\.openURL) private var openURL

    var body: some View {
        Section {
            Toggle(isOn: $reminders.remindsHolidays) {
                Text(Strings.remindHolidaysLabel)
                Text(Strings.holidayRemindersDetail)
            }
            .accessibilityLabel(Strings.remindHolidaysLabel)
            Toggle(isOn: $reminders.remindsFestivals) {
                Text(Strings.remindFestivalsLabel)
                Text(Strings.festivalRemindersDetail)
            }
            .accessibilityLabel(Strings.remindFestivalsLabel)
            Toggle(isOn: $reminders.remindsBirthdays) {
                Text(Strings.remindBirthdaysLabel)
                Text(Strings.birthdayRemindersDetail)
            }
            .accessibilityLabel(Strings.remindBirthdaysLabel)
            Toggle(isOn: $reminders.remindsCallWindow) {
                Text(Strings.remindCallWindowLabel)
                Text(Strings.callWindowDetail)
            }
            .accessibilityLabel(Strings.remindCallWindowLabel)
            Toggle(isOn: $reminders.remindsDailyBrief) {
                Text(Strings.remindDailyBriefLabel)
                Text(Strings.dailyBriefDetail)
            }
            .accessibilityLabel(Strings.remindDailyBriefLabel)
            if reminders.remindsDailyBrief {
                DatePicker(Strings.dailyBriefTimeLabel, selection: $reminders.dailyBriefTime, displayedComponents: .hourAndMinute)
                    .padding(.leading, 26)
            }
        } header: {
            Text(Strings.remindersSection)
        } footer: {
            HStack(spacing: 16) {
                Text(Strings.notificationsFootnote).font(.footnote).foregroundStyle(.secondary)
                Spacer()
                if let url = URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension?id=\(Bundle.main.bundleIdentifier ?? "")") {
                    Button(Strings.notificationSettingsLabel) { openURL(url) }
                }
            }
        }
    }
}

#if DEBUG
#Preview("Calendar") {
    CalendarSettingsView(calendarWindow: CalendarWindowModel(grid: MonthGridModel(now: AppData.previewInstant)))
        .formStyle(.grouped)
        .frame(width: 560)
}
#endif
