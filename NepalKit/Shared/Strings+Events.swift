// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import NepalKitStore

nonisolated extension Strings {
    static let newEventLabel = "New Event…"
    static let newEventHelp = "Adds a birthday or other date that repeats by the Bikram Sambat date or the tithi"
    static let quickAddSection = "Quick add"
    static let quickAddPrompt = "Hajurba's birthday Kartik 4"
    static func understoodAs(_ title: String, _ date: String) -> String {
        title.isEmpty ? "Understood as \(date)" : "Understood as \(title), \(date)"
    }
    static let eventTitleLabel = "Title"
    static let eventDateLabel = "Date"
    static let gregorianLabel = "Gregorian"
    static let repeatLabel = "Repeat"
    static func repeatTitle(_ rule: EventRepeat, date: BikramSambatDate, settings: DisplaySettings) -> String {
        switch rule {
        case .never: "Never"
        case .yearlyOnDate: "Every year on \(date.formatted(settings, includesYear: false))"
        case .yearlyOnTithi: "Every year on the same tithi"
        case .monthlyOnTithi: "Every month on this tithi"
        }
    }
    static let pakshaLabel = "Paksha"
    static let alertLabel = "Alert"
    static let alertNone = "None"
    static let alertOnTheDay = "On the day, 9 AM"
    static let alertDayBefore = "1 day before, 9 AM"
    static let alertTwoDaysBefore = "2 days before, 9 AM"
    static let alertWeekBefore = "1 week before, 9 AM"
    static let addToAppleCalendarLabel = "Add to Apple Calendar"
    static let showOnWatchLabel = "Show on Apple Watch"
    static let nextThreeDates = "Next three dates"
    static let lunarDatesFootnote = "Lunar dates move each year. NepalKit works them out from the Sun and the Moon."
    static let cancelLabel = "Cancel"
    static let addEventLabel = "Add Event"
    static let yourEventsSection = "Your events"
    static let deleteEventLabel = "Delete"
}
