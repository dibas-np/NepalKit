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
        MenuBarPreview(
            menuBar: menuBar, settings: settings.settings, newDayStart: settings.newDayStart,
            updateAvailable: updateAvailable
        )

        SettingsCard(footnote: Strings.menuBarMoonPhaseFootnote) {
            SettingsRow(title: Strings.menuBarLabelStyle, detail: Strings.labelStyleDetail, symbol: Symbols.labelStyle) {
                Picker(Strings.menuBarLabelStyle, selection: $menuBar.labelStyle) {
                    ForEach(MenuBarLabelStyle.allCases, id: \.self) { style in
                        Text(menuBar.title(for: style, settings: settings.settings)).tag(style)
                    }
                }
                .labelsHidden()
                .fixedSize()
            }
            SettingsDivider()
            SettingsRow(title: Strings.menuBarShowsCalendarIcon, detail: Strings.calendarIconDetail, symbol: Symbols.calendarIcon) {
                SettingsSwitch(title: Strings.menuBarShowsCalendarIcon, isOn: $menuBar.showsCalendarIcon)
            }
            SettingsDivider()
            SettingsRow(title: Strings.menuBarShowsMoonPhase, detail: Strings.moonPhaseDetail, symbol: Symbols.moonPhase) {
                SettingsSwitch(title: Strings.menuBarShowsMoonPhase, isOn: $menuBar.showsMoonPhase)
            }
        }

        SettingsCard(title: Strings.menuBarFormatSection, footnote: Strings.menuBarTimeFootnote(settings.timeReference)) {
            Group {
                SettingsRow(title: Strings.menuBarShowsWeekday, symbol: Symbols.weekday) {
                    SettingsSwitch(title: Strings.menuBarShowsWeekday, isOn: $menuBar.showsWeekday)
                }
                SettingsDivider()
                SettingsRow(title: Strings.menuBarShowsYear, symbol: Symbols.year) {
                    SettingsSwitch(title: Strings.menuBarShowsYear, isOn: $menuBar.showsYear)
                }
                SettingsDivider()
                SettingsRow(title: Strings.menuBarShowsTime, symbol: Symbols.time) {
                    SettingsSwitch(title: Strings.menuBarShowsTime, isOn: $menuBar.showsTime)
                }
            }
            .disabled(menuBar.labelStyle != .date)
            Group {
                SettingsRow(title: Strings.menuBarUsesTwentyFourHourClock, isNested: true) {
                    SettingsSwitch(title: Strings.menuBarUsesTwentyFourHourClock, isOn: $menuBar.usesTwentyFourHourClock)
                }
                SettingsRow(title: Strings.menuBarShowsSeconds, isNested: true) {
                    SettingsSwitch(title: Strings.menuBarShowsSeconds, isOn: $menuBar.showsSeconds)
                }
            }
            .disabled(!menuBar.format.showsClock)
        }

        SettingsCard(title: Strings.newDayStartLabel, footnote: Strings.newDayStartFootnote) {
            SettingsRow(title: Strings.newDayStartLabel, detail: Strings.newDayDetail, symbol: Symbols.newDay) {
                Picker(Strings.newDayStartLabel, selection: $settings.newDayStart) {
                    ForEach(NewDayStart.allCases, id: \.self) { start in
                        Text(Strings.newDayStartTitle(start)).tag(start)
                    }
                }
                .labelsHidden()
                .fixedSize()
            }
        }

        if let reminders {
            RemindersCard(reminders: reminders)
        }
    }
}

private struct RemindersCard: View {
    @Bindable var reminders: RemindersModel

    var body: some View {
        SettingsCard(title: Strings.remindersSection, footnote: Strings.remindersFootnote) {
            SettingsRow(title: Strings.remindHolidaysLabel, detail: Strings.holidayRemindersDetail, symbol: Symbols.holidays) {
                SettingsSwitch(title: Strings.remindHolidaysLabel, isOn: $reminders.remindsHolidays)
            }
            SettingsDivider()
            SettingsRow(title: Strings.remindFestivalsLabel, detail: Strings.festivalRemindersDetail, symbol: Symbols.festivals) {
                SettingsSwitch(title: Strings.remindFestivalsLabel, isOn: $reminders.remindsFestivals)
            }
            SettingsDivider()
            SettingsRow(title: Strings.remindBirthdaysLabel, detail: Strings.birthdayRemindersDetail, symbol: Symbols.birthdays) {
                SettingsSwitch(title: Strings.remindBirthdaysLabel, isOn: $reminders.remindsBirthdays)
            }
            SettingsDivider()
            SettingsRow(title: Strings.remindCallWindowLabel, detail: Strings.callWindowDetail, symbol: Symbols.callWindow) {
                SettingsSwitch(title: Strings.remindCallWindowLabel, isOn: $reminders.remindsCallWindow)
            }
            SettingsDivider()
            SettingsRow(title: Strings.remindDailyBriefLabel, detail: Strings.dailyBriefDetail, symbol: Symbols.dailyBrief) {
                SettingsSwitch(title: Strings.remindDailyBriefLabel, isOn: $reminders.remindsDailyBrief)
            }
            if reminders.remindsDailyBrief {
                SettingsRow(title: Strings.dailyBriefTimeLabel, isNested: true) {
                    DatePicker(Strings.dailyBriefTimeLabel, selection: $reminders.dailyBriefTime, displayedComponents: .hourAndMinute)
                        .labelsHidden()
                }
            }
        }
    }
}

private struct MenuBarPreview: View {
    let menuBar: MenuBarModel
    let settings: DisplaySettings
    let newDayStart: NewDayStart
    let updateAvailable: Bool

    var body: some View {
        SettingsCard(title: Strings.menuBarPreviewCaption, footnote: spokenPreview) {
            Group {
                if let moon = menuBar.moonPhase(newDayStart: newDayStart) {
                    Text("\(Image(systemName: moon.rawValue)) \(preview)")
                } else {
                    Text(preview)
                }
            }
            .font(.title3.monospacedDigit())
            .textSelection(.enabled)
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(.vertical, 10)
            .glassEffect(.regular, in: .capsule)
            .accessibilityLabel(Strings.menuBarPreviewCaption)
            .accessibilityValue(preview)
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
