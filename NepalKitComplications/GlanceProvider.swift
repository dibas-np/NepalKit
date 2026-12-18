// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitWatchSupport
import WidgetKit

/// A week of glances, one from each Nepal midnight.
struct GlanceProvider: TimelineProvider {
    func placeholder(in context: Context) -> GlanceEntry {
        GlanceEntry(date: .now, glance: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (GlanceEntry) -> Void) {
        completion(GlanceEntry(date: .now, glance: WatchGlance.at(.now, settings: WatchSettings.current)))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<GlanceEntry>) -> Void) {
        let settings = WatchSettings.current
        let entries = WatchGlance.entryDates(from: .now).map { GlanceEntry(date: $0, glance: WatchGlance.at($0, settings: settings)) }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}
