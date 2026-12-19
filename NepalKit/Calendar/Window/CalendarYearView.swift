// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import SwiftUI

struct CalendarYearView: View {
    let model: CalendarWindowModel
    let settings: DisplaySettings

    var body: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 200), spacing: 16)], spacing: 16) {
                ForEach(model.grid.yearMonths) { month in
                    CalendarMiniMonth(month: month, settings: settings) { model.open(month.month) }
                }
            }
            .padding()
            if let today = model.grid.today, today.year == model.grid.shown.year,
               let position = model.grid.dayOfYear(today), let left = model.grid.daysToNewYear(from: today) {
                Text(Strings.yearProgress(day: position.day, of: position.of, daysLeft: left, year: today.year, digits: settings.digits))
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .padding(.bottom)
            }
            VStack(alignment: .leading) {
                MonthGridYearNotes(model: model.grid, settings: settings)
            }
            .padding(.horizontal)
        }
    }
}

private struct CalendarMiniMonth: View {
    let month: CalendarYearMonth
    let settings: DisplaySettings
    let open: () -> Void

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 2), count: 7)

    var body: some View {
        Button(action: open) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline) {
                    Text(BikramSambatDate.monthName(month.month.month, style: settings.monthNames))
                        .font(.headline)
                    Spacer()
                    Text(Strings.miniMonthStart(month.gregorianStart, digits: settings.digits))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                LazyVGrid(columns: columns, spacing: 2) {
                    ForEach(month.cells.enumerated(), id: \.offset) { _, day in
                        CalendarMiniDay(day: day, settings: settings)
                    }
                }
            }
            .padding(12)
            .glassEffect(in: .rect(cornerRadius: 12))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(BikramSambatDate.monthName(month.month.month, style: settings.monthNames))
        .accessibilityHint(Strings.openMonthHint)
    }
}

private struct CalendarMiniDay: View {
    let day: CalendarYearDay?
    let settings: DisplaySettings

    var body: some View {
        if let day {
            Text(settings.digits.format(day.day))
                .font(.caption2)
                .monospacedDigit()
                .foregroundStyle(day.isToday ? Color.white : day.isSaturday && !day.isMarked ? Color.holiday : .primary)
                .frame(maxWidth: .infinity, minHeight: 18)
                .background {
                    if day.isToday {
                        Circle().fill(Color.todayFill)
                    } else if day.isMarked {
                        Circle().fill(ObservanceKind.festival.color.opacity(0.25))
                    }
                }
        } else {
            Color.clear.frame(height: 18)
        }
    }
}
