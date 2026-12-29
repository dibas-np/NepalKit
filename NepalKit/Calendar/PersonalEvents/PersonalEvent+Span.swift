// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore

extension PersonalEvent {
    /// The span of a timed event that touches `day` in `timeZone`. The event's own zone can
    /// be a day ahead or behind, and it can run past midnight.
    func span(on day: BikramSambatDate, in timeZone: TimeZone, dataset: CalendarDataset = AppData.dataset) -> DateInterval? {
        guard let time, let shown = GregorianDate(day, in: dataset) else { return nil }
        for offset in -2 ... 1 {
            guard let date = shown.advanced(byDays: offset).flatMap({ BikramSambatDate($0, in: dataset) }),
                  nextDates(from: date, count: 1, in: dataset).first == date, let span = time.span(startingOn: date, in: dataset),
                  AppleCalendarModel.days(from: span.start, to: span.end, in: timeZone).contains(shown)
            else { continue }
            return span
        }
        return nil
    }
}
