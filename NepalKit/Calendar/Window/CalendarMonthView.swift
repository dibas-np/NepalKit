// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import SwiftUI

struct CalendarMonthView: View {
    let model: CalendarWindowModel
    let settings: DisplaySettings

    var body: some View {
        let headers = model.grid.weekdayHeaders(settings: settings)
        let spokenHeaders = model.grid.spokenWeekdayHeaders(settings: settings)
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                ForEach(0 ..< 7, id: \.self) { column in
                    Text(headers[column])
                        .font(.callout)
                        .foregroundStyle(model.grid.isWeeklyHolidayColumn(column) ? Color.holiday : Color.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)
                        .accessibilityLabel(spokenHeaders[column])
                }
            }
            Grid(horizontalSpacing: 1, verticalSpacing: 1) {
                ForEach(model.grid.weeks.enumerated(), id: \.offset) { _, week in
                    GridRow {
                        ForEach(week.enumerated(), id: \.offset) { _, day in
                            if let day {
                                CalendarDayCell(model: model, day: day, settings: settings)
                            } else {
                                Color.clear.background(.background)
                            }
                        }
                    }
                }
            }
            .background(.separator)
            .overlay(alignment: .top) { Divider() }
        }
    }
}

private struct CalendarDayCell: View {
    let model: CalendarWindowModel
    let day: MonthGridDay
    let settings: DisplaySettings

    var body: some View {
        let isSelected = model.isSelected(day)
        Button { model.select(day) } label: {
            // An overlay never sizes the row, so every week gets an equal share and extra chips clip.
            Color.clear
                .overlay(alignment: .topLeading) {
                    CalendarDayCellContent(model: model, day: day, settings: settings)
                }
                .clipped()
                .opacity(day.isInShownMonth ? 1 : 0.4)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .background(isSelected ? AnyShapeStyle(.tint.opacity(0.1)) : AnyShapeStyle(.background))
        .accessibilityLabel(model.grid.spokenLabel(for: day, settings: settings))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct CalendarDayCellContent: View {
    let model: CalendarWindowModel
    let day: MonthGridDay
    let settings: DisplaySettings

    var body: some View {
        let chips = model.chips(for: day, settings: settings)
        VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline) {
                CalendarDayNumber(
                    text: model.grid.dayText(day, settings: settings),
                    isToday: day.isToday, isHoliday: model.marksAsHoliday(day)
                )
                Spacer(minLength: 4)
                Text(model.gregorianLabel(for: day, settings: settings))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            ForEach(chips.shown, id: \.self) { chip in
                CalendarChipView(chip: chip)
            }
            if chips.more > 0 {
                Text(Strings.moreChips(chips.more, digits: settings.digits))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(6)
    }
}

private struct CalendarDayNumber: View {
    let text: String
    let isToday: Bool
    let isHoliday: Bool

    var body: some View {
        Text(text)
            .font(.title3.weight(.semibold))
            .monospacedDigit()
            .foregroundStyle(isToday ? AnyShapeStyle(.white) : isHoliday ? AnyShapeStyle(.holiday) : AnyShapeStyle(.primary))
            .padding(.horizontal, isToday ? 7 : 0)
            .glassEffect(isToday ? .regular.tint(.crimson) : .identity, in: .capsule)
    }
}

private struct CalendarChipView: View {
    let chip: CalendarChip

    var body: some View {
        Text(chip.title)
            .font(.caption.weight(.medium))
            .lineLimit(1)
            .foregroundStyle(.holiday)
            .padding(.horizontal, 5)
            .padding(.vertical, 1)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassEffect(.regular.tint(.crimson.opacity(chip.isHoliday ? 0.35 : 0.15)), in: .rect(cornerRadius: 5))
    }
}
