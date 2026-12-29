// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitWatchSupport
import SwiftUI

struct EventRowView: View {
    let row: WatchEventRow

    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text(row.title)
                    .font(.body)
                Text([row.dateText, row.timeText].compactMap(\.self).joined(separator: " · "))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(row.daysText)
                .font(.footnote)
                .monospacedDigit()
                .foregroundStyle(row.daysAway == 0 ? AnyShapeStyle(.purple) : AnyShapeStyle(.secondary))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(row.spoken)
    }
}
