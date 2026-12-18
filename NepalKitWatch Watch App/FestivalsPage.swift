// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import NepalKitWatchSupport
import SwiftUI

struct FestivalsPage: View {
    @State private var rows: [WatchFestivalRow] = []
    @State private var eventRows: [WatchEventRow] = []
    private let synced = WatchSyncedData.shared
    @AppStorage(WatchSettings.digitsKey, store: WatchSettings.store) private var digits = ""
    @AppStorage(WatchSettings.monthNamesKey, store: WatchSettings.store) private var monthNames = ""

    private var settings: DisplaySettings { WatchSettings.display(digits: digits, monthNames: monthNames) }

    var body: some View {
        List {
            if let next = rows.first {
                NavigationLink {
                    FestivalDetailView(row: next)
                } label: {
                    FestivalCountdownView(next: next, settings: settings)
                }
                .listRowBackground(Color.clear)
            } else {
                Text(WatchDayCopy.noFestivals)
                    .foregroundStyle(.secondary)
            }
            Section(WatchDayCopy.eventsHeader) {
                ForEach(eventRows) { row in
                    NavigationLink {
                        EventDetailView(row: row)
                    } label: {
                        EventRowView(row: row)
                    }
                }
                if eventRows.isEmpty {
                    Text(WatchDayCopy.noEvents)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .listRowBackground(Color.clear)
                }
            }
            if rows.count > 1 {
                Section(WatchDayCopy.moreFestivalsHeader) {
                    ForEach(rows.dropFirst()) { row in
                        NavigationLink {
                            FestivalDetailView(row: row)
                        } label: {
                            FestivalRowView(row: row)
                        }
                    }
                }
            }
        }
        .navigationTitle(WatchDayCopy.festivalsTitle)
        .onAppear(perform: load)
        .onChange(of: digits, load)
        .onChange(of: monthNames, load)
        .onChange(of: synced.events, load)
    }
}

extension FestivalsPage {
    private func load() {
        let today = GregorianDate.today()
        rows = today.map { WatchFestivalRow.upcoming(after: $0, settings: settings) } ?? []
        eventRows = today.map { WatchEventRow.upcoming(synced.events, from: $0, settings: settings) } ?? []
    }
}

private struct FestivalCountdownView: View {
    let next: WatchFestivalRow
    let settings: DisplaySettings

    var body: some View {
        VStack(alignment: .leading) {
            Text(settings.digits.format(next.daysAway))
                .font(.largeTitle.bold())
                .foregroundStyle(.red)
            Text(WatchDayCopy.daysTo(next.name, days: next.daysAway))
                .font(.footnote)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(next.spoken)
    }
}

private struct FestivalRowView: View {
    let row: WatchFestivalRow

    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text(row.name)
                    .font(.body)
                Text(row.dateText)
                    .font(.footnote)
                    .foregroundStyle(row.isPublicHoliday ? AnyShapeStyle(.red) : AnyShapeStyle(.secondary))
            }
            Spacer()
            Text(row.daysText)
                .font(.footnote)
                .monospacedDigit()
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(row.spoken)
    }
}
