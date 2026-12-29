// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitStore
import SwiftUI

/// An event drawn at its hours in the day and week views.
struct CalendarTimedItem: Identifiable {
    let item: CalendarItem
    let title: String
    let color: Color
    let start: Date
    let end: Date

    var id: CalendarItem { item }
}

extension CalendarWindowModel {
    func timedItems(on day: MonthGridDay) -> [CalendarTimedItem] {
        let theirs = (appleCalendar?.events(on: day.gregorian) ?? []).filter { !$0.isAllDay }.map {
            CalendarTimedItem(item: .apple($0), title: $0.title, color: $0.color, start: $0.start, end: $0.end)
        }
        let own = (personalEvents?.events(on: day.bikramSambat) ?? []).compactMap { event in
            event.span(on: day.bikramSambat, in: grid.timeZone, dataset: grid.dataset).map {
                CalendarTimedItem(
                    item: .personal(event), title: event.title, color: ObservanceKind.personalEvent.color, start: $0.start, end: $0.end
                )
            }
        }
        return theirs + own
    }
}
