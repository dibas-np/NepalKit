// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore

enum CalendarTimeLayout {
    static let hourHeight: Double = 60
    static let dayHeight = hourHeight * 24
    static let minimumEventHeight = hourHeight / 2

    static func midnight(_ day: GregorianDate, in timeZone: TimeZone) -> Date? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar.date(from: DateComponents(year: day.year, month: day.month, day: day.day))
    }

    static func placement(of event: AppleCalendarEvent, on day: GregorianDate, in timeZone: TimeZone) -> (top: Double, height: Double)? {
        guard !event.isAllDay, let start = midnight(day, in: timeZone) else { return nil }
        let top = offset(of: event.start, from: start)
        let bottom = offset(of: event.end, from: start)
        guard bottom > 0, top < dayHeight else { return nil }
        let clippedTop = max(0, top)
        return (clippedTop, max(minimumEventHeight, min(dayHeight, bottom) - clippedTop))
    }

    static func nowOffset(_ now: Date, on day: GregorianDate, in timeZone: TimeZone) -> Double? {
        guard let start = midnight(day, in: timeZone) else { return nil }
        let offset = offset(of: now, from: start)
        return (0 ..< dayHeight).contains(offset) ? offset : nil
    }

    private static func offset(of date: Date, from start: Date) -> Double {
        date.timeIntervalSince(start) / 3600 * hourHeight
    }
}
