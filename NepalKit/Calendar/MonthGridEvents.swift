// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import NepalKitStore
import SwiftData
import SwiftUI

struct MonthGridEvent: Hashable, Identifiable {
    let id: String
    let title: String
    let time: String?
    let color: Color
}

extension MonthGridModel {
    func events(apple: AppleCalendarModel?, personal: PersonalEventsModel?) -> [GregorianDate: [MonthGridEvent]] {
        let days = weeks.joined().compactMap(\.self)
        guard let first = days.first, let last = days.last else { return [:] }
        var byDay: [GregorianDate: [MonthGridEvent]] = [:]
        for (day, events) in apple?.events(from: first.gregorian, days: days.count, timeZone: timeZone) ?? [:] {
            byDay[day] = events.map { event in
                MonthGridEvent(
                    id: event.id, title: event.title,
                    time: event.isAllDay ? nil : AppleCalendarModel.timeText(for: event, in: timeZone),
                    color: event.color
                )
            }
        }
        let own = personal?.byDay(from: first.bikramSambat, through: last.bikramSambat) ?? [:]
        for day in days {
            for event in own[day.bikramSambat] ?? [] {
                byDay[day.gregorian, default: []].append(MonthGridEvent(
                    id: "own \(event.persistentModelID.hashValue)", title: event.title, time: nil,
                    color: ObservanceKind.personalEvent.color
                ))
            }
        }
        return byDay
    }
}
