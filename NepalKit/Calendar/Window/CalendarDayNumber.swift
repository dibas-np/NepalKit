// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import SwiftUI

struct CalendarDayNumber: View {
    let model: CalendarWindowModel
    let day: MonthGridDay
    let settings: DisplaySettings

    private var style: Color {
        if day.isToday { return .white }
        if model.fillsAsHoliday(day) { return .onHolidayFill }
        return day.isWeeklyHoliday ? .holiday : .primary
    }

    var body: some View {
        let isFilled = model.fillsAsHoliday(day)
        Text(model.grid.dayText(day, settings: settings))
            .font(.title3.weight(.semibold))
            .monospacedDigit()
            .foregroundStyle(style)
            .padding(.horizontal, day.isToday || isFilled ? 7 : 0)
            .background {
                if isFilled, !day.isToday { HolidayFill(shape: .capsule) }
            }
            .glassEffect(day.isToday ? .regular.tint(.todayFill) : .identity, in: .capsule)
    }
}
