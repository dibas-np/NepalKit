// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import NepalKitWatchSupport
import SwiftUI

struct EventDetailView: View {
    let row: WatchEventRow

    var body: some View {
        ScrollView {
            VStack(alignment: .leading) {
                Text(row.caption)
                    .font(.caption2)
                    .foregroundStyle(.purple)
                Text(row.title)
                    .font(.title3.bold())
                if let lunar = row.lunarText {
                    Text(lunar)
                }
                Text(row.dateText)
                if let time = row.timeText {
                    Text(time)
                }
                Text(row.gregorianText)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Text(row.repeatText)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                if let alert = row.alertText {
                    Text(alert)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .scenePadding(.minimum, edges: .horizontal)
        }
        .navigationTitle(WatchDayCopy.eventsHeader)
    }
}

#Preview("Event") {
    let aama = WatchEvent(key: "1", title: "Aama", date: BikramSambatDate(year: 2083, month: 9, day: 14), alertDaysBefore: 1)
    if let row = WatchEventRow.upcoming([aama], from: GregorianDate(year: 2026, month: 12, day: 16), settings: .watch).first {
        EventDetailView(row: row)
    }
}
