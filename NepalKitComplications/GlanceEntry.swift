// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitWatchSupport
import WidgetKit

struct GlanceEntry: TimelineEntry {
    let date: Date
    let glance: WatchGlance?

    var relevance: TimelineEntryRelevance? {
        glance.map { TimelineEntryRelevance(score: $0.relevance) }
    }
}
