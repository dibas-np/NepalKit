// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import SwiftUI

struct CalendarSidebar: View {
    @Bindable var model: CalendarWindowModel
    let settings: DisplaySettings

    var body: some View {
        List {
            if !model.searchText.isEmpty {
                CalendarSearchResults(model: model, settings: settings)
            }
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
            if let appleCalendar = model.appleCalendar {
                Section(Strings.fromCalendarSection) {
                    AppleCalendarRows(model: appleCalendar)
                }
            }
        }
        .searchable(text: $model.searchText, placement: .sidebar, prompt: Strings.searchCalendarPrompt)
        .onSubmit(of: .search) { Task { await model.ask?.submit(model.searchText, settings: settings) } }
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

private struct CalendarSearchResults: View {
    let model: CalendarWindowModel
    let settings: DisplaySettings

    var body: some View {
        let results = model.searchResults(settings: settings)
        Section(Strings.searchResultsSection) {
            if model.ask?.isRouting == true {
                ProgressView(Strings.askThinking).controlSize(.small)
            } else if results.isEmpty {
                Text(Strings.noSearchResults).foregroundStyle(.secondary)
            }
            ForEach(results) { result in
                Button { model.go(to: result.date) } label: {
                    VStack(alignment: .leading) {
                        Text(result.title)
                        Text(result.detail)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

private struct AppleCalendarRows: View {
    let model: AppleCalendarModel
    @Environment(\.openURL) private var openURL

    var body: some View {
        switch model.access {
        case .fullAccess:
            if model.calendars.isEmpty {
                Text(Strings.noCalendars).foregroundStyle(.secondary)
            }
            ForEach(model.calendars) { calendar in
                Toggle(isOn: Binding(get: { model.isShown(calendar) }, set: { model.setShown($0, for: calendar) })) {
                    Label {
                        Text(calendar.title)
                    } icon: {
                        Image(systemName: Symbols.calendarDot.rawValue)
                            .foregroundStyle(calendar.color)
                    }
                }
                .toggleStyle(.checkbox)
            }
        case .notDetermined:
            Text(Strings.calendarEventsInvitation)
                .font(.caption)
                .foregroundStyle(.secondary)
            Button(Strings.showCalendarEvents) {
                Task { await model.requestAccess() }
            }
        case .denied, .writeOnly:
            Text(Strings.calendarAccessDenied)
                .font(.caption)
                .foregroundStyle(.secondary)
            Button(Strings.openPrivacySettings) {
                openURL(AppleCalendarModel.privacySettingsURL)
            }
        }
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
                    Text(today.detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .glassEffect(in: .rect(cornerRadius: 12))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(spoken(now: context.date))
            }
        }
    }
}
