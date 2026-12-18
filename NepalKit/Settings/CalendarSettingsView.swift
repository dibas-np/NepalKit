// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import SwiftUI

struct CalendarSettingsView: View {
    @Bindable var calendarWindow: CalendarWindowModel

    var body: some View {
        SettingsCard(title: Strings.calendarWindowSection, footnote: Strings.calendarFiltersFootnote) {
            SettingsRow(title: Strings.festivalsLabel, detail: Strings.festivalsShownDetail, symbol: Symbols.festivals) {
                SettingsSwitch(title: Strings.festivalsLabel, isOn: $calendarWindow.showsFestivals)
            }
            SettingsDivider()
            SettingsRow(title: Strings.publicHolidaysLabel, detail: Strings.holidaysShownDetail, symbol: Symbols.holidays) {
                SettingsSwitch(title: Strings.publicHolidaysLabel, isOn: $calendarWindow.showsHolidays)
            }
        }
    }
}

#if DEBUG
#Preview("Calendar tab") {
    CalendarSettingsView(calendarWindow: CalendarWindowModel(grid: MonthGridModel(now: AppData.previewInstant)))
        .frame(width: 460)
}
#endif
