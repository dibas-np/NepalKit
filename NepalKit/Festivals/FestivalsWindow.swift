// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import SwiftUI

/// Upcoming festivals and holidays, with a detail for the one chosen.
struct FestivalsWindow: View {
    static let id = "festivals"

    @Bindable var model: FestivalsModel
    let settings: DisplaySettingsModel
    var appleCalendar: AppleCalendarModel?

    var body: some View {
        NavigationSplitView {
            FestivalList(model: model, settings: settings.settings)
                .navigationSplitViewColumnWidth(min: 260, ideal: 300, max: 380)
        } detail: {
            if let item = model.selected {
                FestivalDetail(model: model, item: item, settings: settings.settings, appleCalendar: appleCalendar)
            } else {
                ContentUnavailableView(Strings.noFestivalsTitle, systemImage: Symbols.calendar.rawValue)
            }
        }
        .navigationTitle(Strings.festivalsWindowTitle)
        .frame(minWidth: 700, minHeight: 480)
        .onAppear {
            DockPresence.shared.windowOpened()
            model.refreshToday(now: .now)
        }
        .onDisappear { DockPresence.shared.windowClosed() }
    }
}

private struct FestivalList: View {
    @Bindable var model: FestivalsModel
    let settings: DisplaySettings

    var body: some View {
        List(selection: $model.selectionID) {
            ForEach(model.shown) { item in
                FestivalRow(item: item, daysUntil: model.daysUntil(item), settings: settings)
                    .tag(item.id)
            }
        }
        .overlay {
            if model.shown.isEmpty {
                ContentUnavailableView(
                    Strings.noFestivalsTitle, systemImage: Symbols.calendar.rawValue,
                    description: Text(model.filter == .following && model.searchText.isEmpty
                                      ? Strings.noFestivalsFollowed : Strings.noFestivalsMatch)
                )
            }
        }
        .safeAreaInset(edge: .top) {
            Picker(Strings.festivalFilterLabel, selection: $model.filter) {
                ForEach(FestivalFilter.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(.horizontal)
            .padding(.vertical, 6)
        }
        .searchable(text: $model.searchText, placement: .sidebar, prompt: Strings.searchFestivalsPrompt)
    }
}

private struct FestivalRow: View {
    let item: FestivalItem
    let daysUntil: Int?
    let settings: DisplaySettings

    var body: some View {
        HStack(spacing: 10) {
            VStack(spacing: 0) {
                Text(BikramSambatDate.monthName(item.date.month, style: settings.monthNames))
                    .font(.caption2)
                Text(settings.digits.format(item.date.day))
                    .font(.headline)
            }
            .frame(width: 52, height: 44)
            .glassEffect(.regular.tint((item.isPublicHoliday ? ObservanceKind.publicHoliday : .festival).color.opacity(0.4)),
                         in: .rect(cornerRadius: 8))
            VStack(alignment: .leading, spacing: 2) {
                Text(item.festival.name(style: settings.monthNames))
                    .lineLimit(2)
                Text([item.isPublicHoliday ? Strings.publicHoliday(.nationwide, monthNames: .transliterated) : nil,
                      daysUntil.map { Strings.countdown($0, digits: settings.digits) }]
                    .compactMap { $0 }.joined(separator: " · "))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }
}

private struct FestivalDetail: View {
    let model: FestivalsModel
    let item: FestivalItem
    let settings: DisplaySettings
    let appleCalendar: AppleCalendarModel?
    @State private var calendarMessage: String?

    var body: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.festival.name(style: settings.monthNames))
                        .font(.largeTitle)
                        .bold()
                    Text(item.festival.name(style: settings.monthNames == .nepali ? .transliterated : .nepali))
                        .font(.title3)
                        .foregroundStyle(.secondary)
                    Text("\(item.date.formatted(settings)) · \(item.gregorian.formatted(digits: settings.digits))")
                    HStack {
                        if item.isPublicHoliday {
                            FestivalBadge(title: Strings.publicHoliday(.nationwide, monthNames: .transliterated), kind: .publicHoliday)
                        }
                        switch item.festival.kind {
                        case .nationalDay: FestivalBadge(title: Strings.nationalDayLabel, kind: .festival)
                        case .internationalDay: FestivalBadge(title: Strings.internationalDayLabel, kind: .festival)
                        case .festival: EmptyView()
                        }
                    }
                }
                if let days = model.daysUntil(item) {
                    Text(Strings.countdown(days, digits: settings.digits))
                        .font(.title)
                        .bold()
                        .monospacedDigit()
                        .foregroundStyle(Color.today)
                }
            }
            Section {
                Toggle(Strings.followFestivalLabel, isOn: Binding(
                    get: { model.isFollowed(item) }, set: { model.setFollowed($0, item) }
                ))
                Button(Strings.addToCalendarLabel) {
                    let event = CalendarEvent(
                        title: item.festival.name(style: settings.monthNames),
                        notes: "\(item.date.formatted(settings)) · \(item.gregorian.formatted(digits: settings.digits))",
                        date: item.gregorian
                    )
                    Task {
                        guard let appleCalendar else { return }
                        calendarMessage = AppleCalendarModel.message(for: await appleCalendar.add(event))
                    }
                }
                if let calendarMessage {
                    Text(calendarMessage).foregroundStyle(.secondary)
                }
            } header: {
                Text(Strings.yourPlanSection)
            } footer: {
                Text(Strings.followFestivalFootnote)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            GreetingCardSection(item: item, settings: settings)
            Section {
                Text(Strings.festivalDataNote)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .onChange(of: item) { calendarMessage = nil }
    }
}

private struct FestivalBadge: View {
    let title: String
    let kind: ObservanceKind

    var body: some View {
        Text(title)
            .font(.caption)
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .glassEffect(.regular.tint(kind.color.opacity(0.5)), in: .capsule)
    }
}

#if DEBUG
#Preview("Festivals") {
    FestivalsWindow(model: FestivalsModel(), settings: .preview)
        .frame(width: 900, height: 600)
}
#endif
