// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore

nonisolated extension Strings {
    static let newEventLabel = "New Event…"
    static let newEventOnDayHelp = "Adds an event on this day in the Calendar window"
    static let newEventHelp = "Adds a birthday or other date that repeats by the Bikram Sambat date or the tithi"
    static let quickAddSection = "Quick add"
    static let quickAddPrompt = "Type an event and its date, like Hajurba's birthday Kartik 4"
    static func understoodAs(_ title: String, _ date: String) -> String {
        title.isEmpty ? "Understood as \(date)" : "Understood as \(title), \(date)"
    }
    static let eventTitleLabel = "Title"
    static let eventLocationLabel = "Location or video link"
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
    static let startsLabel = "Starts"
    static let endsLabel = "Ends"
    static let endsNextDayLabel = "Ends the next day"
    static func timeZoneName(_ zone: TimeZone, now: Date = .now) -> String {
        zone.secondsFromGMT(for: now) == TimeZone.nepal.secondsFromGMT(for: now)
            ? nepalTimeLabel : zone.localizedName(for: .generic, locale: Locale(identifier: "en")) ?? zone.identifier
    }
    static let alertLabel = "Alert"
    static func timedAlert(_ minutes: Int?) -> String {
        guard let minutes else { return alertNone }
        guard minutes > 0 else { return "At the start" }
        return Duration.seconds(minutes * 60).formatted(.units(allowed: [.days, .hours, .minutes], width: .wide)) + " before"
    }
    static let alertNone = "None"
    static let alertOnTheDay = "On the day, 9 AM"
    static let alertDayBefore = "1 day before, 9 AM"
    static let alertTwoDaysBefore = "2 days before, 9 AM"
    static let alertWeekBefore = "1 week before, 9 AM"
    static let addToAppleCalendarLabel = "Show in Apple Calendar"
    /// The calendar NepalKit keeps in Apple Calendar for the events it shows there.
    static let nepalKitCalendarTitle = "NepalKit"
    static let showInAppleCalendarHelp = "Keeps this event's dates for the next two years in the NepalKit calendar, on your other devices through iCloud"
    static func copyNotes(_ bikramSambat: String) -> String { "\(bikramSambat). Kept by NepalKit: change or delete it there." }
    static let showOnWatchLabel = "Show on Apple Watch"
    static let showOnWatchHelp = "Lists it under Your events on Apple Watch, with its alert there."
    static let nextThreeDates = "Next three dates"
    static func nextDatesRangeEnd(_ bsYear: Int, digits: DigitScript) -> String {
        "NepalKit's calendar ends with \(digits.format(bsYear)) BS, so later dates aren't shown."
    }
    static let lunarDatesFootnote = "Lunar dates move each year. NepalKit works them out from the Sun and the Moon."
    static let cancelLabel = "Cancel"
    static let addEventLabel = "Add Event"
    static let yourEventsSection = "Your events"
    static let deleteEventLabel = "Delete"
    static let editEventLabel = "Edit…"
    static let saveLabel = "Save"
    static let deleteAppleEventMessage = "It's deleted from Apple Calendar too, on every device that shows it."
    static let changeEventFailed = "Apple Calendar didn't save the change."
    static let holidayTomorrowTitle = "Tomorrow is a public holiday"
    static func monthBeginsTitle(_ month: String) -> String { "\(month) begins tomorrow" }
    static func festivalSoonTitle(_ name: String, days: Int) -> String { "\(name) in \(days) days" }
    static let openMonthAction = "Open Month"
    static let remindersSection = "Reminders"
    static let remindHolidaysLabel = "Public holidays"
    static let remindFestivalsLabel = "Festivals you follow"
    static let remindBirthdaysLabel = "Birthdays and your events"
    static let remindersFootnote = "Public holidays the evening before, followed festivals two days before, your events at the alert you chose, and, if you turn it on, a morning brief of the day."
    static let remindCallWindowLabel = "Family call window"
    static let remindDailyBriefLabel = "Morning brief"
    static let paperTitle = "Dates from the Picture"
    static let paperReading = "Reading the picture…"
    static let paperReadingSlowly = "When macOS hasn't read Devanagari for a while, the first picture can take up to a minute. After that, each picture takes a moment."
    static let paperFoundNothing = "NepalKit found no dates in this picture. Try a clearer photo of the invitation or patro page."
    static let paperPickLabel = "Add from Picture"
    static let paperPickHelp = "Find the dates on an invitation or a patro page. You can also drop or paste a picture on the calendar."
    static func paperAdd(_ count: Int, digits: DigitScript) -> String {
        count == 1 ? "Add 1 Event".replacing("1", with: digits.format(1)) : "Add \(digits.format(count)) Events"
    }
    static let dailyBriefTimeLabel = "Time"
    static func briefHoliday(_ names: String) -> String { names.isEmpty ? "Public holiday" : "Public holiday: \(names)" }
    static func briefMoreEvents(_ count: Int, digits: DigitScript) -> String { "and \(digits.format(count)) more" }
    static func briefNext(_ name: String, days: Int, digits: DigitScript) -> String {
        days == 1 ? "\(name) tomorrow" : "\(name) in \(digits.format(days)) days"
    }
    // Event details, as a double-click shows them.
    static let eventDetailsHint = "Shows the event's details"
    static let openEventHelp = "Shows the event's details in the Calendar window"
    static let todaysEventsLabel = "Today's events"
    static let alsoCalledLabel = "Also called"
    static let holidayLabel = "Holiday"
    static let phoneLabel = "Phone"
    static let appleCalendarLabel = "Apple Calendar"
    static let shownValue = "Shown"
    static let calendarLabel = "Calendar"
    static let timeLabel = "Time"
    static let locationLabel = "Location"
    static let joinCallLabel = "Join"
    static func eventCount(_ count: Int) -> String { count == 1 ? "1 event" : "\(count) events" }
    static let peopleLabel = "People"
    static let notesLabel = "Notes"
    static func repeats(_ recurrence: EventRecurrence) -> String {
        let every = recurrence.interval
        return switch recurrence.frequency {
        case .daily: every == 1 ? "Repeats daily" : "Repeats every \(every) days"
        case .weekly: every == 1 ? "Repeats weekly" : "Repeats every \(every) weeks"
        case .monthly: every == 1 ? "Repeats monthly" : "Repeats every \(every) months"
        case .yearly: every == 1 ? "Repeats yearly" : "Repeats every \(every) years"
        }
    }
    static func alertBefore(_ seconds: TimeInterval) -> String {
        guard seconds > 0 else { return "Alert at start" }
        let length = Duration.seconds(seconds).formatted(.units(allowed: [.days, .hours, .minutes], width: .wide))
        return "Alert \(length) before start"
    }
    static func response(_ response: EventAttendee.Response) -> String {
        switch response {
        case .accepted: "Accepted"
        case .declined: "Declined"
        case .tentative: "Maybe"
        case .pending: "Hasn't replied"
        }
    }
    static func deleteRepeatingTitle(_ title: String) -> String { "Delete “\(title)”?" }
    static let deleteRepeatingMessage = "It repeats, so deleting it removes all of its dates."
    static let callWindowTitle = "A good time to call home"
    static func callWindowBody(until: String) -> String { "Everyone is awake until \(until)." }
    static func callWindowRange(from start: String, to end: String) -> String { "\(start) to \(end)" }
}
