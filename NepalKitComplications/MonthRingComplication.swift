// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitWatchSupport
import SwiftUI
import WidgetKit

/// Today's Bikram Sambat day inside a ring that fills as the month goes by.
struct MonthRingComplication: Widget {
    /// Renaming this removes placed complications from users' faces.
    nonisolated static let kind = "NepalKitMonthRing"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: GlanceProvider()) { entry in
            MonthRingView(glance: entry.glance)
                .containerBackground(.clear, for: .widget)
        }
        .configurationDisplayName("Month ring")
        .description("Today's Bikram Sambat day, ringed by how far through the month it is.")
        .supportedFamilies([.accessoryCircular])
    }
}

private struct MonthRingView: View {
    let glance: WatchGlance?
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced

    var body: some View {
        if let glance {
            Gauge(value: glance.monthProgress) {
                Text(glance.monthName)
            } currentValueLabel: {
                Text(glance.dayText).bold()
            }
            .gaugeStyle(.accessoryCircularCapacity)
            .tint(.red.opacity(isLuminanceReduced ? Crimson.dimmedOpacity : 1))
            .accessibilityLabel(glance.spoken)
        } else {
            Gauge(value: 0) { EmptyView() }
                .gaugeStyle(.accessoryCircularCapacity)
                .redacted(reason: .placeholder)
        }
    }
}
