// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitWatchSupport
import SwiftUI

struct WatchMonthGrid: View {
    let month: WatchMonth

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)

    var body: some View {
        VStack(alignment: .leading) {
            Text(month.title)
                .font(.headline)
                .accessibilityLabel(month.spokenTitle)
                .accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: columns) {
                ForEach(0 ..< month.weekdays.count + month.cells.count, id: \.self) { index in
                    if index < month.weekdays.count {
                        Text(month.weekdays[index])
                            .font(.caption2)
                            .foregroundStyle(month.isWeeklyHolidayColumn(index) ? AnyShapeStyle(.red) : AnyShapeStyle(.secondary))
                            .accessibilityHidden(true)
                    } else if let day = month.cells[index - month.weekdays.count] {
                        WatchMonthDay(day: day)
                    } else {
                        Color.clear
                            .accessibilityHidden(true)
                    }
                }
            }
        }
        .id(month.id)
    }
}

private struct WatchMonthDay: View {
    let day: WatchMonth.Day

    var body: some View {
        Text(day.text)
            .font(.caption2)
            .monospacedDigit()
            .foregroundStyle(day.isWeeklyHoliday || day.isHoliday ? AnyShapeStyle(.red) : AnyShapeStyle(.primary))
            .frame(maxWidth: .infinity)
            .overlay {
                if day.isToday {
                    Circle().strokeBorder(.red, lineWidth: 1.5)
                }
            }
            .overlay(alignment: .bottom) {
                if day.hasFestival, !day.isHoliday {
                    Circle()
                        .fill(.orange)
                        .frame(width: 3, height: 3)
                        .accessibilityHidden(true)
                }
            }
            .accessibilityLabel(day.spoken)
    }
}
