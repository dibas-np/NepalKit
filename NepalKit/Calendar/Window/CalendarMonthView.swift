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
            // One container renders every chip's glass together, rather than a
            // glass pass per chip.
            GlassEffectContainer(spacing: 0) {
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
        // The day is a button under its chips, which are clicked on their own,
        // as Calendar's events are; a click anywhere else selects the day.
        Button { model.select(day) } label: {
            Color.clear.contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(model.grid.spokenLabel(for: day, settings: settings))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        // An overlay never sizes the row, so every week gets an equal share and extra chips clip.
        .overlay(alignment: .topLeading) {
            CalendarDayCellContent(model: model, day: day, settings: settings)
        }
        .clipped()
        .opacity(day.isInShownMonth ? 1 : 0.4)
        .background(isSelected ? AnyShapeStyle(.tint.opacity(0.1)) : AnyShapeStyle(.background))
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
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            ForEach(chips.shown, id: \.self) { chip in
                if let item = chip.item {
                    CalendarItemView(model: model, day: day, item: item, settings: settings) { isSelected in
                        CalendarChipView(chip: chip, isSelected: isSelected)
                    }
                } else {
                    CalendarChipView(chip: chip, isSelected: false)
                        .allowsHitTesting(false)
                }
            }
            if chips.more > 0 {
                Text(Strings.moreChips(chips.more, digits: settings.digits))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .allowsHitTesting(false)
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
            .glassEffect(isToday ? .regular.tint(.todayFill) : .identity, in: .capsule)
    }
}

private struct CalendarChipView: View {
    let chip: CalendarChip
    /// Selected, as Calendar shows a selected event: filled with its colour.
    let isSelected: Bool

    var body: some View {
        Text(chip.title)
            .font(.caption.weight(.medium))
            .lineLimit(1)
            .foregroundStyle(isSelected ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
            .padding(.horizontal, 5)
            .padding(.vertical, 1)
            .frame(maxWidth: .infinity, alignment: .leading)
            .observanceGlass(chip.kind, opacity: isSelected ? 1 : 0.3, in: .rect(cornerRadius: 5))
    }
}
