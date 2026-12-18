// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import SwiftUI

/// An item on the calendar, clicked the way Calendar's events are: a click
/// selects it, a double-click shows it in full.
struct CalendarItemView<Content: View>: View {
    let model: CalendarWindowModel
    let day: MonthGridDay
    let item: CalendarItem
    let settings: DisplaySettings
    @ViewBuilder let content: (_ isSelected: Bool) -> Content
    @State private var showsDetail = false

    var body: some View {
        let isSelected = model.selectedItem == item
        content(isSelected)
            .contentShape(.rect)
            // A double-click opens the details, as in Calendar, which needs the
            // tap count; the single click selects at once.
            .onTapGesture(count: 2) { open() }
            .simultaneousGesture(TapGesture().onEnded { model.select(item, on: day) })
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
            .accessibilityAction { open() }
            .accessibilityHint(Strings.eventDetailsHint)
            .popover(isPresented: $showsDetail, arrowEdge: .trailing) {
                CalendarItemPopover(
                    detail: model.detail(for: item, on: day, settings: settings),
                    delete: model.canDelete(item) ? { showsDetail = false; model.deleteSelectedEvent() } : nil
                )
            }
    }

    private func open() {
        model.select(item, on: day)
        showsDetail = true
    }
}

/// An item's details, in the popover a double-click opens.
struct CalendarItemPopover: View {
    let detail: CalendarItemDetail
    var delete: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label {
                Text(detail.title)
                    .font(.headline)
                    .textSelection(.enabled)
            } icon: {
                Image(systemName: Symbols.calendarDot.rawValue)
                    .foregroundStyle(detail.kind.color)
            }
            Text(detail.date)
                .foregroundStyle(.secondary)
            if !detail.facts.isEmpty {
                Grid(alignment: .leadingFirstTextBaseline, verticalSpacing: 4) {
                    ForEach(detail.facts, id: \.self) { fact in
                        GridRow {
                            Text(fact.label)
                                .foregroundStyle(.secondary)
                                .gridColumnAlignment(.trailing)
                            Text(fact.value)
                                .textSelection(.enabled)
                        }
                    }
                }
            }
            if let notes = detail.notes {
                Divider()
                Text(notes)
                    .textSelection(.enabled)
            }
            if let delete {
                Divider()
                Button(Strings.deleteEventLabel, systemImage: Symbols.delete.rawValue, role: .destructive, action: delete)
            }
        }
        .padding()
        .frame(width: 300, alignment: .leading)
    }
}

#if DEBUG
#Preview("Event details") {
    CalendarItemPopover(
        detail: CalendarItemDetail(
            title: "Hajurba's birthday", kind: .personalEvent, date: "Sunday, 5 Poush 2083 · 20 December 2026",
            facts: [
                .init(label: Strings.repeatLabel, value: "Every year on the same tithi"),
                .init(label: Strings.alertLabel, value: Strings.alertDayBefore),
                .init(label: Strings.appleWatchLabel, value: Strings.shownValue),
            ]
        ),
        delete: {}
    )
}
#endif
