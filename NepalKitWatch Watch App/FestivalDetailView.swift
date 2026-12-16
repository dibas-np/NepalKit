// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import NepalKitWatchSupport
import SwiftUI

/// One festival: when it falls in both calendars, and Remind me.
struct FestivalDetailView: View {
    let row: WatchFestivalRow
    @State private var status: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading) {
                Text(WatchDayCopy.relative(row.daysAway, digits: WatchSettings.display(in: .standard).digits).uppercased())
                    .font(.caption2)
                    .foregroundStyle(.red)
                Text(row.name)
                    .font(.title3.bold())
                Text(row.dateText)
                Text(row.gregorianText)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                if row.isPublicHoliday {
                    Text(WatchDayCopy.publicHoliday)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
                if WatchReminder.festival(row, now: .now) != nil {
                    Button(WatchDayCopy.remindMe, systemImage: "bell") {
                        Task { status = await WatchReminderScheduler.remind(row) }
                    }
                    .buttonStyle(.glassProminent)
                    .disabled(status != nil)
                }
                if let status {
                    Text(status)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .scenePadding(.minimum, edges: .horizontal)
        }
        .navigationTitle(WatchDayCopy.festivalsTitle)
    }
}

#Preview("Festival") {
    if let row = WatchFestivalRow.upcoming(after: GregorianDate(year: 2026, month: 12, day: 16), count: 1, settings: .watch).first {
        FestivalDetailView(row: row)
    }
}
