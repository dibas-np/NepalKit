// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import SwiftUI

struct CalendarSettingsView: View {
    @Bindable var calendarWindow: CalendarWindowModel

    var body: some View {
        Form {
            Section {
                Toggle(Strings.festivalsLabel, isOn: $calendarWindow.showsFestivals)
                Toggle(Strings.publicHolidaysLabel, isOn: $calendarWindow.showsHolidays)
            } header: {
                Text(Strings.calendarWindowSection)
            } footer: {
                Text(Strings.calendarFiltersFootnote)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}

#if DEBUG
#Preview("Calendar tab") {
    CalendarSettingsView(calendarWindow: CalendarWindowModel(grid: MonthGridModel(now: AppData.previewInstant)))
        .frame(width: 460)
}
#endif
