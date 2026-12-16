// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitWatchSupport
import WidgetKit

struct GlanceEntry: TimelineEntry {
    let date: Date
    let glance: WatchGlance?

    /// Raised on the last day of a month and the eve of a festival, for the Smart Stack.
    var relevance: TimelineEntryRelevance? {
        glance.map { TimelineEntryRelevance(score: $0.relevance) }
    }
}
