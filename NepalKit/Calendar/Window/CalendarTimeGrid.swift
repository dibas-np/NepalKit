// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import SwiftUI

/// The day and week views: a column per day with its events placed by time,
/// all-day events above, and a line at the current time.
struct CalendarTimeGrid: View {
    @Bindable var model: CalendarWindowModel
    let days: [MonthGridDay]
    let settings: DisplaySettings
    /// Opens on the working day, from 8 AM.
    @State private var position = ScrollPosition(id: 8, anchor: .top)

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 0) {
                Color.clear.frame(width: CalendarHourLabels.width, height: 1)
                ForEach(days, id: \.self) { day in
                    CalendarTimeGridHeader(model: model, day: day, settings: settings)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            Divider()
            ScrollView {
                HStack(alignment: .top, spacing: 0) {
                    CalendarHourLabels(settings: settings)
                    ForEach(days, id: \.self) { day in
                        CalendarDayColumn(model: model, day: day, settings: settings)
                    }
                }
            }
            .scrollPosition($position)
            .frame(maxHeight: .infinity)
            .layoutPriority(1)
        }
    }
}

private struct CalendarTimeGridHeader: View {
    let model: CalendarWindowModel
    let day: MonthGridDay
    let settings: DisplaySettings

    var body: some View {
        let isSelected = model.isSelected(day)
        VStack(spacing: 2) {
            Button { model.select(day) } label: {
                VStack(spacing: 2) {
                    Text(MonthGridModel.shortWeekdayName(day.weekday, style: settings.monthNames))
                        .font(.caption)
                        .foregroundStyle(day.isWeeklyHoliday ? Color.holiday : .secondary)
                    Text(model.grid.dayText(day, settings: settings))
                        .font(.title3)
                        .bold()
                        .foregroundStyle(day.isToday ? Color.today : model.marksAsHoliday(day) ? Color.holiday : .primary)
                    Text(model.gregorianLabel(for: day, settings: settings))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(model.grid.spokenLabel(for: day, settings: settings))
            .accessibilityAddTraits(isSelected ? .isSelected : [])
            // Beside the day's button, not in it, so each is clicked on its own.
            ForEach(model.allDayChips(for: day, settings: settings), id: \.self) { chip in
                if let item = chip.item {
                    CalendarItemView(model: model, day: day, item: item, settings: settings) { isSelected in
                        CalendarAllDayChip(chip: chip, isSelected: isSelected)
                    }
                } else {
                    CalendarAllDayChip(chip: chip, isSelected: false)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
        .background(isSelected ? AnyShapeStyle(.quaternary) : AnyShapeStyle(.clear), in: .rect(cornerRadius: 8))
    }
}

private struct CalendarAllDayChip: View {
    let chip: CalendarChip
    let isSelected: Bool

    var body: some View {
        Text(chip.title)
            .font(.caption2)
            .lineLimit(1)
            .foregroundStyle(isSelected ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity)
            .observanceGlass(chip.kind, opacity: isSelected ? 1 : 0.5, in: .capsule)
    }
}

private struct CalendarHourLabels: View {
    static let width: CGFloat = 52
    let settings: DisplaySettings

    var body: some View {
        VStack(spacing: 0) {
            ForEach(0 ..< 24, id: \.self) { hour in
                Text(Strings.hourLabel(hour, digits: settings.digits))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .frame(width: Self.width, height: CalendarTimeLayout.hourHeight, alignment: .topTrailing)
                    .padding(.trailing, 6)
                    .id(hour)
            }
        }
        .scrollTargetLayout()
        .accessibilityHidden(true)
    }
}

private struct CalendarDayColumn: View {
    let model: CalendarWindowModel
    let day: MonthGridDay
    let settings: DisplaySettings

    var body: some View {
        let events = model.appleCalendar?.events(on: day.gregorian) ?? []
        ZStack(alignment: .top) {
            VStack(spacing: 0) {
                ForEach(0 ..< 24, id: \.self) { _ in
                    Divider().frame(height: CalendarTimeLayout.hourHeight, alignment: .top)
                }
            }
            ForEach(events) { event in
                if let place = CalendarTimeLayout.placement(of: event, on: day.gregorian, in: model.grid.timeZone) {
                    CalendarItemView(model: model, day: day, item: .apple(event), settings: settings) { isSelected in
                        CalendarTimedEvent(event: event, timeZone: model.grid.timeZone, isSelected: isSelected)
                    }
                    .frame(height: place.height)
                    .offset(y: place.top)
                }
            }
            if day.isToday {
                TimelineView(.everyMinute) { context in
                    if let offset = CalendarTimeLayout.nowOffset(context.date, on: day.gregorian, in: model.grid.timeZone) {
                        Rectangle()
                            .fill(Color.today)
                            .frame(height: 2)
                            .offset(y: offset)
                            .accessibilityHidden(true)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, minHeight: CalendarTimeLayout.dayHeight, alignment: .top)
        .overlay(alignment: .leading) { Divider() }
    }
}

private struct CalendarTimedEvent: View {
    let event: AppleCalendarEvent
    let timeZone: TimeZone
    let isSelected: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(event.title)
                .font(.caption)
                .bold()
            Text(AppleCalendarModel.timeText(for: event, in: timeZone))
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(4)
        .foregroundStyle(isSelected ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
        .glassEffect(.regular.tint(event.color.opacity(isSelected ? 1 : 0.4)), in: .rect(cornerRadius: 6))
        .padding(.horizontal, 2)
        .accessibilityElement(children: .combine)
    }
}
