// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import NepalKitWatchSupport
import SwiftUI
import WidgetKit

struct NepalTimeComplication: Widget {
    /// Renaming this removes placed complications from users' faces.
    nonisolated static let kind = "NepalKitNepalTime"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: NepalTimeProvider()) { entry in
            NepalTimeView(date: entry.date, settings: entry.settings)
                .containerBackground(.clear, for: .widget)
        }
        .configurationDisplayName("Nepal Time")
        .description("The time in Nepal.")
        .supportedFamilies([.accessoryCircular, .accessoryInline])
    }
}

struct NepalTimeEntry: TimelineEntry {
    let date: Date
    var settings = WatchSettings.current
}

struct NepalTimeProvider: TimelineProvider {
    func placeholder(in context: Context) -> NepalTimeEntry {
        NepalTimeEntry(date: .now)
    }

    func getSnapshot(in context: Context, completion: @escaping (NepalTimeEntry) -> Void) {
        completion(NepalTimeEntry(date: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<NepalTimeEntry>) -> Void) {
        let settings = WatchSettings.current
        let entries = WatchNepalTime.minuteDates(from: .now).map { NepalTimeEntry(date: $0, settings: settings) }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

private struct NepalTimeView: View {
    let date: Date
    let settings: DisplaySettings
    @Environment(\.widgetFamily) private var family

    var body: some View {
        Group {
            if family == .accessoryInline {
                Text(WatchNepalTime.dateAndTime(at: date, settings: settings))
            } else {
                ZStack {
                    AccessoryWidgetBackground()
                    VStack(spacing: 0) {
                        Text(WatchDayCopy.nepalTimeShort)
                            .font(.caption2.bold())
                            .crimson()
                        Text(WatchNepalTime.text(at: date, settings: settings))
                            .font(.headline.bold())
                            .minimumScaleFactor(0.6)
                    }
                }
            }
        }
        .accessibilityLabel(family == .accessoryInline ? WatchNepalTime.spokenDateAndTime(at: date) : WatchNepalTime.spoken(at: date))
    }
}
