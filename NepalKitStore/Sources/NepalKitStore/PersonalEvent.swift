// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import SwiftData

/// A date the user saves in NepalKit, such as a tithi birthday.
///
/// Written to CloudKit's rules so it can sync later: every property has a
/// default, nothing is unique, and there are no required relationships.
@Model
public final class PersonalEvent {
    public var title: String = ""
    /// The event's first Bikram Sambat date.
    public var year: Int = 2083
    public var month: Int = 1
    public var day: Int = 1
    public var repeatRule: String = EventRepeat.never.rawValue
    /// The lunar month and tithi number for an event that follows the Moon.
    public var lunarMonth: Int = 0
    public var tithiNumber: Int = 0
    /// Days before each date to alert, or nil for no alert.
    public var alertDaysBefore: Int?
    /// The hour of the alert, in Nepal Time.
    public var alertHour: Int = 9
    public var showsOnWatch: Bool = true
    /// Whether the Mac keeps its dates in the NepalKit calendar in Apple Calendar.
    public var showsInAppleCalendar: Bool = false
    /// Unused since the NepalKit calendar keeps the copies; kept so synced stores stay readable.
    public var calendarEventIdentifier: String?
    public var phoneNumber: String = ""
    /// A place, or the link to a video call.
    public var location: String = ""
    public var notes: String = ""
    /// Minutes after midnight in `timeZoneIdentifier`, or nil for an all-day event.
    public var startMinute: Int?
    public var durationMinutes: Int = 60
    public var timeZoneIdentifier: String = ""
    /// Minutes before the start to alert, or nil for no alert. All-day events use `alertDaysBefore`.
    public var alertMinutesBefore: Int?
    public var createdAt: Date = Date.now

    public init(
        title: String, date: BikramSambatDate, repeats: EventRepeat = .never, lunarDay: LunarDay? = nil,
        alertDaysBefore: Int? = nil, showsOnWatch: Bool = true, showsInAppleCalendar: Bool = false
    ) {
        self.title = title
        year = date.year
        month = date.month
        day = date.day
        repeatRule = repeats.rawValue
        lunarMonth = lunarDay?.month ?? 0
        tithiNumber = lunarDay?.tithi.number ?? 0
        self.alertDaysBefore = alertDaysBefore
        self.showsOnWatch = showsOnWatch
        self.showsInAppleCalendar = showsInAppleCalendar
    }

    public var date: BikramSambatDate {
        get { BikramSambatDate(year: year, month: month, day: day) }
        set {
            year = newValue.year
            month = newValue.month
            day = newValue.day
        }
    }

    /// Nil for an all-day event.
    public var time: EventTime? {
        get {
            startMinute.map {
                EventTime(
                    startMinute: $0, durationMinutes: durationMinutes, timeZone: TimeZone(identifier: timeZoneIdentifier) ?? .nepal
                )
            }
        }
        set {
            startMinute = newValue?.startMinute
            guard let newValue else { return }
            durationMinutes = newValue.durationMinutes
            timeZoneIdentifier = newValue.timeZone.identifier
        }
    }

    public var repeats: EventRepeat {
        get { EventRepeat(rawValue: repeatRule) ?? .never }
        set { repeatRule = newValue.rawValue }
    }

    public var lunarDay: LunarDay? {
        get { Tithi(number: tithiNumber).flatMap { LunarDay(month: lunarMonth, tithi: $0) } }
        set {
            lunarMonth = newValue?.month ?? 0
            tithiNumber = newValue?.tithi.number ?? 0
        }
    }

    /// The next `count` dates on or after `from`.
    public func nextDates(from: BikramSambatDate, count: Int, in dataset: CalendarDataset = .bundled) -> [BikramSambatDate] {
        repeats.dates(startingOn: date, lunarDay: lunarDay, from: from, count: count, in: dataset)
    }
}
