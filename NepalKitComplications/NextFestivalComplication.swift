// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitWatchSupport
import SwiftUI
import WidgetKit

/// Today's date and the days to the next festival.
struct NextFestivalComplication: Widget {
    /// Renaming this removes placed complications from users' faces.
    nonisolated static let kind = "NepalKitNextFestival"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: GlanceProvider()) { entry in
            NextFestivalView(glance: entry.glance)
                .containerBackground(.clear, for: .widget)
        }
        .configurationDisplayName("Next festival")
        .description("Today's Bikram Sambat date and the days to the next festival.")
        .supportedFamilies([.accessoryRectangular])
    }
}

private struct NextFestivalView: View {
    let glance: WatchGlance?

    var body: some View {
        VStack(alignment: .leading) {
            Text(WatchDayCopy.appName)
                .font(.caption2.bold())
                .textCase(.uppercase)
                .crimson()
            Text(glance?.dateText ?? "")
                .font(.headline.bold())
            if let festival = glance?.nextFestival {
                Text(festival)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(glance?.spoken ?? "")
        .redacted(reason: glance == nil ? .placeholder : [])
    }
}
