// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import SwiftUI

struct CalendarSidebar: View {
    @Bindable var model: CalendarWindowModel
    let settings: DisplaySettings

    var body: some View {
        List {
            Section(Strings.calendarSidebarSection) {
                CalendarFilterRow(
                    title: Strings.festivalsLabel, count: model.festivalCount,
                    isOn: $model.showsFestivals, settings: settings
                )
                CalendarFilterRow(
                    title: Strings.publicHolidaysLabel, count: model.holidayCount,
                    isOn: $model.showsHolidays, settings: settings
                )
            }
        }
        .safeAreaInset(edge: .bottom) {
            TodayInNepalCard(settings: settings)
                .padding()
        }
    }
}

private struct CalendarFilterRow: View {
    let title: String
    let count: Int
    @Binding var isOn: Bool
    let settings: DisplaySettings

    var body: some View {
        Toggle(isOn: $isOn) {
            HStack {
                Text(title)
                Spacer()
                Text(settings.digits.format(count))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        }
        .toggleStyle(.checkbox)
        .accessibilityLabel("\(title), \(count)")
    }
}

private struct TodayInNepalCard: View {
    let settings: DisplaySettings

    private func spoken(now: Date) -> String {
        let latin = DisplaySettings(digits: .latin, monthNames: settings.monthNames)
        guard let today = CalendarWindowModel.todayInNepal(now: now, settings: latin) else { return "" }
        return "\(Strings.todayInNepalLabel), \(today.date), \(today.detail)"
    }

    var body: some View {
        TimelineView(.everyMinute) { context in
            if let today = CalendarWindowModel.todayInNepal(now: context.date, settings: settings) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(Strings.todayInNepalLabel)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(today.date)
                        .font(.title3)
                        .bold()
                        .foregroundStyle(.tint)
                    Text(today.detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(.quaternary.opacity(0.6), in: .rect(cornerRadius: 12))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(spoken(now: context.date))
            }
        }
    }
}
