// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import NepalKitWatchSupport
import SwiftUI

/// The days to the next festival, then the ones after it.
struct FestivalsPage: View {
    @State private var rows: [WatchFestivalRow] = []

    private let settings = DisplaySettings.watch

    var body: some View {
        List {
            if let next = rows.first {
                VStack(alignment: .leading) {
                    Text(settings.digits.format(next.daysAway))
                        .font(.largeTitle.bold())
                        .foregroundStyle(.red)
                    Text(WatchDayCopy.daysTo(next.name, days: next.daysAway))
                        .font(.footnote)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(next.spoken)
                .listRowBackground(Color.clear)
            } else {
                Text(WatchDayCopy.noFestivals)
                    .foregroundStyle(.secondary)
            }
            ForEach(rows.dropFirst()) { row in
                FestivalRowView(row: row)
            }
        }
        .navigationTitle(WatchDayCopy.festivalsTitle)
        .onAppear {
            rows = GregorianDate.today().map { WatchFestivalRow.upcoming(after: $0, settings: settings) } ?? []
        }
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
