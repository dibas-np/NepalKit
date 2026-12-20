// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import SwiftUI

/// Now, then each midnight in Nepal: when the Watch's day screens change.
/// Always On redraws on it rather than every minute.
public struct NepalMidnightSchedule: TimelineSchedule {
    public init() {}

    public func entries(from startDate: Date, mode: TimelineScheduleMode) -> UnfoldFirstSequence<Date> {
        sequence(first: startDate) { TimeZone.nepal.nextMidnight(after: $0) }
    }
}
