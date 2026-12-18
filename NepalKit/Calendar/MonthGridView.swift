// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppKit
import SwiftUI
import NepalKitCore

struct MonthGridView: View {
    static let gridSpacing: CGFloat = 4
    static let cellCorner: CGFloat = 10

    let model: MonthGridModel
    let settings: DisplaySettings
    let clock: ClockModel
    var appleCalendar: AppleCalendarModel?
    var isActive = true
    /// The person's own events, marked beside Apple Calendar's.
    var personalEvents: PersonalEventsModel?

    @State private var selected: MonthGridDay?
    @State private var events: [GregorianDate: [MonthGridEvent]] = [:]
    @State private var calendarMessage: String?

    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            MonthGridHeader(model: model, settings: settings, clock: clock)

            if model.isTodayPastSupportedRange {
                Text(Strings.monthGridPastRange(model.lastSupportedBSYear, digits: settings.digits))
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityLabel(Strings.monthGridPastRange(model.lastSupportedBSYear, digits: .latin))
            }

            MonthGridDays(model: model, settings: settings, events: events, selected: $selected)
            MonthGridLegend()
            MonthGridYearNotes(model: model, settings: settings)

            if let day = selected {
                let detail = model.detail(for: day, settings: settings)
                MonthGridDayDetailCard(
                    detail: detail,
                    events: events[day.gregorian] ?? [],
                    copy: { model.copy(detail) },
                    addToCalendar: {
                        let event = model.calendarEvent(for: day, settings: settings)
                        Task {
                            guard let appleCalendar else { return }
                            calendarMessage = AppleCalendarModel.message(for: await appleCalendar.add(event))
                        }
                    },
                    calendarMessage: calendarMessage,
                    close: { selected = nil }
                )
            }
        }
        .onChange(of: model.shown) { selected = nil }
        // Read when the month or a calendar changes, and only while the Month tab shows.
        .onChange(of: model.shown) { readEvents() }
        .onChange(of: isActive, initial: true) { readEvents() }
        .onChange(of: appleCalendar?.revision) { readEvents() }
        .onChange(of: personalEvents?.events) { readEvents() }
        .onChange(of: selected) { calendarMessage = nil }
        .onAppear { model.refreshToday(now: clock.now) }
        .background { TodayFollower(clock: clock, model: model) }
        // `.edit` makes the grid focusable without Full Keyboard Access.
        .focusable(isActive, interactions: .edit)
        .focusEffectDisabled()
        .focused($isFocused)
        .defaultFocus($isFocused, true)
        .onKeyPress(.leftArrow) {
            model.page(by: -1)
            return .handled
        }
        .onKeyPress(.rightArrow) {
            model.page(by: 1)
            return .handled
        }
        .modifier(ScrollPaging(model: model, isActive: isActive))
    }
}

extension MonthGridView {
    fileprivate func readEvents() {
        guard isActive else { return }
        events = model.events(apple: appleCalendar, personal: personalEvents)
    }
}

private struct ScrollPaging: ViewModifier {
    let model: MonthGridModel
    let isActive: Bool
    @State private var isHovering = false
    /// Read by the monitor's closure, which is created once and would otherwise
    /// capture a stale `isActive`.
    @State private var isActiveNow = true
    @State private var monitor: Any?

    func body(content: Content) -> some View {
        content
            .contentShape(.rect)
            .onHover { isHovering = $0 }
            .onChange(of: isActive, initial: true) { isActiveNow = isActive }
            .onAppear {
                guard monitor == nil else { return }
                monitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { event in
                    guard isActiveNow, isHovering else { return event }
                    model.scroll(
                        deltaY: event.scrollingDeltaY,
                        phase: MonthScrollPager.Phase(phase: event.phase, momentumPhase: event.momentumPhase)
                    )
                    return nil
                }
            }
            .onDisappear {
                if let monitor { NSEvent.removeMonitor(monitor) }
                monitor = nil
            }
    }
}

private struct TodayFollower: View {
    let clock: ClockModel
    let model: MonthGridModel

    var body: some View {
        Color.clear
            .onChange(of: clock.now) { _, now in model.refreshToday(now: now) }
    }
}

private struct MonthGridHeader: View {
    let model: MonthGridModel
    let settings: DisplaySettings
    let clock: ClockModel

    var body: some View {
        HStack(spacing: 6) {
            VStack(alignment: .leading, spacing: 0) {
                Text(model.title(settings: settings))
                    .font(.title3.bold())
                    .accessibilityLabel(model.spokenTitle(settings: settings))
                    .accessibilityAddTraits(.isHeader)
                if let span = model.gregorianSpan(settings: settings) {
                    Text(span)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .accessibilityLabel(model.spokenGregorianSpan() ?? span)
                }
            }

            Spacer(minLength: 4)

            GlassEffectContainer(spacing: 6) {
                HStack(spacing: 6) {
                    Button(Strings.previousMonthLabel, systemImage: Symbols.previousMonth.rawValue, action: model.showPreviousMonth)
                        .labelStyle(.iconOnly)
                        .buttonBorderShape(.circle)
                        .disabled(!model.canShowPreviousMonth)

                    Button(Strings.todayLabel) {
                        model.showToday(now: clock.now)
                    }
                    .buttonBorderShape(.capsule)
                    .disabled(model.isShowingTodayMonth)
                    .accessibilityHint(Strings.showTodayHelp)

                    Button(Strings.nextMonthLabel, systemImage: Symbols.nextMonth.rawValue, action: model.showNextMonth)
                        .labelStyle(.iconOnly)
                        .buttonBorderShape(.circle)
                        .disabled(!model.canShowNextMonth)
                }
                .buttonStyle(.glass)
            }
        }
        .symbolRenderingMode(.monochrome)
    }
}

/// What red means, and that the month pages with a scroll.
private struct MonthGridLegend: View {
    var body: some View {
        HStack(spacing: 12) {
            Text(Strings.monthGridHolidayLegend).foregroundStyle(.holiday)
            Text(Strings.monthGridScrollLegend)
        }
        .font(.caption2)
        .foregroundStyle(.secondary)
    }
}

private struct MonthGridYearNotes: View {
    let model: MonthGridModel
    let settings: DisplaySettings

    var body: some View {
        let notes = model.yearNotes(digits: settings.digits)
        let spoken = model.yearNotes(digits: .latin)
        ForEach(notes.indices, id: \.self) { index in
            Text(notes[index])
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityLabel(spoken[index])
        }
    }
}

private struct MonthGridDays: View {
    let model: MonthGridModel
    let settings: DisplaySettings
    let events: [GregorianDate: [MonthGridEvent]]
    @Binding var selected: MonthGridDay?

    var body: some View {
        let headers = model.weekdayHeaders(settings: settings)
        let spokenHeaders = model.spokenWeekdayHeaders(settings: settings)
        Grid(horizontalSpacing: MonthGridView.gridSpacing, verticalSpacing: MonthGridView.gridSpacing) {
            GridRow {
                ForEach(0 ..< 7, id: \.self) { column in
                    Text(headers[column])
                        .font(.caption)
                        .foregroundStyle(model.isWeeklyHolidayColumn(column) ? Color.holiday : Color.secondary)
                        .frame(maxWidth: .infinity)
                        .accessibilityLabel(spokenHeaders[column])
                }
            }
            ForEach(GridSlot.weeks(model.weeks)) { week in
                GridRow {
                    ForEach(week.slots) { slot in
                        let cell = slot.day
                        if let cell, cell.isInShownMonth {
                            dayButton(cell)
                        } else if let cell {
                            MonthGridCell(day: cell, model: model, settings: settings, events: events[cell.gregorian] ?? [])
                        } else {
                            Color.clear
                                .frame(maxWidth: .infinity)
                                .accessibilityHidden(true)
                        }
                    }
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Strings.monthGridDaysLabel)
    }

    private func dayButton(_ day: MonthGridDay) -> some View {
        Button {
            selected = selected == day ? nil : day
        } label: {
            MonthGridCell(day: day, model: model, settings: settings, events: events[day.gregorian] ?? [], isSelected: selected == day)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(model.spokenLabel(for: day, settings: settings))
        .accessibilityAddTraits(day.isToday || selected == day ? .isSelected : [])
        .accessibilityHint(Strings.monthGridDayHelp)
    }
}

struct GridSlot: Identifiable {
    let id: AnyHashable
    let day: MonthGridDay?

    struct Week: Identifiable {
        let id: AnyHashable
        let slots: [GridSlot]
    }

    static func weeks(_ weeks: [[MonthGridDay?]]) -> [Week] {
        weeks.enumerated().map { row, week in
            let slots = week.enumerated().map { column, day in
                GridSlot(id: day.map { AnyHashable($0.gregorian) } ?? AnyHashable("empty \(row) \(column)"), day: day)
            }
            let first = week.compactMap { $0 }.first
            return Week(id: first.map { AnyHashable($0.gregorian) } ?? AnyHashable("empty \(row)"), slots: slots)
        }
    }
}

private struct MonthGridCell: View {
    let day: MonthGridDay
    let model: MonthGridModel
    let settings: DisplaySettings
    var events: [MonthGridEvent] = []
    var isSelected = false

    private static let markSize: CGFloat = 4
    private static let mostMarks = 3

    /// A dot for a festival, then one for each event in its calendar's colour, as
    /// Calendar marks a small month.
    private var marks: [AnyShapeStyle] {
        if day.isToday { return Array(repeating: AnyShapeStyle(.white), count: min(Self.mostMarks, markCount)) }
        let festival = day.showsFestivalMark ? [AnyShapeStyle(.tint)] : []
        return Array((festival + events.map { AnyShapeStyle($0.color) }).prefix(Self.mostMarks))
    }

    private var markCount: Int { (day.showsFestivalMark ? 1 : 0) + events.count }

    private var dayStyle: AnyShapeStyle {
        if !day.isInShownMonth { return AnyShapeStyle(.tertiary) }
        if day.isToday { return AnyShapeStyle(.white) }
        return day.isMarkedAsHoliday ? AnyShapeStyle(.holiday) : AnyShapeStyle(.primary)
    }

    private var gregorianStyle: AnyShapeStyle {
        if !day.isInShownMonth { return AnyShapeStyle(.tertiary) }
        return day.isToday ? AnyShapeStyle(.white.opacity(0.85)) : AnyShapeStyle(.secondary)
    }

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: MonthGridView.cellCorner) }

    var body: some View {
        VStack(spacing: 0) {
            Text(model.dayText(day, settings: settings))
                .font(.title3.weight(.semibold))
                .foregroundStyle(dayStyle)
            Text(model.gregorianDayText(day, settings: settings))
                .font(.caption2)
                .foregroundStyle(gregorianStyle)
            HStack(spacing: 2) {
                ForEach(marks.indices, id: \.self) { index in
                    Circle().fill(marks[index]).frame(width: Self.markSize, height: Self.markSize)
                }
            }
            .frame(height: Self.markSize)
            .padding(.top, 1)
        }
        .monospacedDigit()
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity)
        .background {
            if day.isInShownMonth, !day.isToday { shape.fill(Color(nsColor: .quaternarySystemFill)) }
        }
        // Today is the one crimson day, as on the date card.
        .glassEffect(day.isToday ? .regular.tint(.todayFill) : .identity, in: shape)
        .overlay {
            if isSelected {
                shape.strokeBorder(.tint, lineWidth: 1.5)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(model.spokenLabel(for: day, settings: settings))
        .accessibilityValue(events.isEmpty ? "" : Strings.eventCount(events.count))
        .accessibilityAddTraits(day.isToday ? .isSelected : [])
        .accessibilityHidden(!day.isInShownMonth)
    }
}

#if DEBUG
#Preview("Month grid") {
    MonthGridView(
        model: MonthGridModel(now: AppData.previewInstant),
        settings: DisplaySettings(digits: .latin, monthNames: .transliterated),
        clock: ClockModel(now: AppData.previewInstant, refreshes: false),
    )
    .padding()
    .frame(width: 340)
}
#endif
