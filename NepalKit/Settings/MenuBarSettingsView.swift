// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import SwiftUI

struct MenuBarSettingsView: View {
    @Bindable var menuBar: MenuBarModel
    @Bindable var settings: DisplaySettingsModel
    var reminders: RemindersModel?
    let updateAvailable: Bool

    var body: some View {
        Form {
            MenuBarPreview(
                menuBar: menuBar, settings: settings.settings, newDayStart: settings.newDayStart,
                updateAvailable: updateAvailable
            )
            Section {
                Picker(Strings.menuBarLabelStyle, selection: $menuBar.labelStyle) {
                    ForEach(MenuBarLabelStyle.allCases, id: \.self) { style in
                        Text(menuBar.title(for: style, settings: settings.settings)).tag(style)
                    }
                }
                Toggle(Strings.menuBarShowsCalendarIcon, isOn: $menuBar.showsCalendarIcon)
                Toggle(Strings.menuBarShowsMoonPhase, isOn: $menuBar.showsMoonPhase)
            } footer: {
                Text(Strings.menuBarMoonPhaseFootnote)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section {
                Picker(Strings.newDayStartLabel, selection: $settings.newDayStart) {
                    ForEach(NewDayStart.allCases, id: \.self) { start in
                        Text(Strings.newDayStartTitle(start)).tag(start)
                    }
                }
            } footer: {
                Text(Strings.newDayStartFootnote)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            if let reminders {
                RemindersSection(reminders: reminders)
            }
            Section {
                Group {
                    Toggle(Strings.menuBarShowsWeekday, isOn: $menuBar.showsWeekday)
                    Toggle(Strings.menuBarShowsYear, isOn: $menuBar.showsYear)
                    Toggle(Strings.menuBarShowsTime, isOn: $menuBar.showsTime)
                }
                .disabled(menuBar.labelStyle != .date)
                Group {
                    Toggle(Strings.menuBarUsesTwentyFourHourClock, isOn: $menuBar.usesTwentyFourHourClock)
                    Toggle(Strings.menuBarShowsSeconds, isOn: $menuBar.showsSeconds)
                }
                .padding(.leading)
                .disabled(!menuBar.format.showsClock)
            } header: {
                Text(Strings.menuBarFormatSection)
            } footer: {
                Text(Strings.menuBarTimeFootnote(settings.timeReference))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}

private struct RemindersSection: View {
    @Bindable var reminders: RemindersModel

    var body: some View {
        Section {
            Toggle(Strings.remindHolidaysLabel, isOn: $reminders.remindsHolidays)
            Toggle(Strings.remindFestivalsLabel, isOn: $reminders.remindsFestivals)
            Toggle(Strings.remindBirthdaysLabel, isOn: $reminders.remindsBirthdays)
            Toggle(Strings.remindCallWindowLabel, isOn: $reminders.remindsCallWindow)
            Toggle(Strings.remindDailyBriefLabel, isOn: $reminders.remindsDailyBrief)
            if reminders.remindsDailyBrief {
                DatePicker(Strings.dailyBriefTimeLabel, selection: $reminders.dailyBriefTime, displayedComponents: .hourAndMinute)
                    .padding(.leading)
            }
        } header: {
            Text(Strings.remindersSection)
        } footer: {
            Text(Strings.remindersFootnote)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }
}

private struct MenuBarPreview: View {
    let menuBar: MenuBarModel
    let settings: DisplaySettings
    let newDayStart: NewDayStart
    let updateAvailable: Bool

    var body: some View {
        Section {
            Group {
                if let moon = menuBar.moonPhase(newDayStart: newDayStart) {
                    Text("\(Image(systemName: moon.rawValue)) \(preview)")
                } else {
                    Text(preview)
                }
            }
                .font(.body.monospacedDigit())
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .glassEffect(.regular, in: .rect(cornerRadius: 8))
                .accessibilityLabel(Strings.menuBarPreviewCaption)
                .accessibilityValue(preview)
        } header: {
            Text(Strings.menuBarPreviewCaption)
        } footer: {
            Text(spokenPreview)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private var preview: String {
        menuBar.title(
            settings: settings,
            in: AppData.dataset,
            updateAvailable: updateAvailable
        )
    }

    private var spokenPreview: String {
        menuBar.spokenTitle(
            settings: settings,
            newDayStart: newDayStart,
            in: AppData.dataset,
            updateAvailable: updateAvailable
        )
    }
}

#if DEBUG
#Preview("Menu Bar tab") {
    MenuBarSettingsView(
        menuBar: MenuBarModel(now: AppData.previewInstant, refreshes: false),
        settings: .preview,
        updateAvailable: false
    )
    .frame(width: 460)
}
#endif
