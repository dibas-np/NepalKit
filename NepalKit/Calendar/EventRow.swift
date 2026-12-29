// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import SwiftUI

struct EventRow: View {
    let event: MonthGridEvent
    let open: () -> Void

    var body: some View {
        Button(action: open) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Capsule().fill(event.color).frame(width: 3, height: 12).accessibilityHidden(true)
                Text(event.title).font(.callout).lineLimit(2)
                Spacer(minLength: 4)
                Text(event.time ?? Strings.allDay).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                Image(systemName: Symbols.nextMonth.rawValue)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .help(Strings.openEventHelp)
        .accessibilityHint(Strings.openEventHelp)
    }
}
