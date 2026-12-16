// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import SwiftUI

/// Redraws at each sunrise in Kathmandu, for views that show today's tithi.
struct SunriseSchedule: TimelineSchedule {
    func entries(from startDate: Date, mode: TimelineScheduleMode) -> some Sequence<Date> {
        sequence(first: startDate) { NewDayStart.nextSunrise(after: $0) }
    }
}
