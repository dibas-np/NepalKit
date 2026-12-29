// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import NepalKitStore

/// The Watch app's and complications' words, in one place.
public enum WatchDayCopy {
    public static let boundaryFull = "Bikram Sambat unavailable"
    public static let boundaryCompact = "Unavailable"
    public static let failureFull = "Date calculation failed"
    public static let failureCompact = "Error"

    public static let appName = "NepalKit"

    // MARK: Complications

    public static let nepalTimeShort = "NPT"

    /// "09:41 in Nepal", for VoiceOver.
    public static func nepalTimeSpoken(_ time: String) -> String {
        "\(time) in Nepal"
    }

    // MARK: Welcome

    public static let welcomeTitle = "Welcome to NepalKit"
    public static let welcomeBody = "The Nepali date, festivals and your family's time, on your wrist."
    public static let continueLabel = "Continue"

    // MARK: Notifications

    public static let holidayTomorrow = "Tomorrow is a public holiday"
    public static let openMonth = "Open month"

    /// "Poush starts tomorrow".
    public static func monthStartsTomorrow(_ month: String) -> String {
        "\(month) starts tomorrow"
    }

    /// "In 2 days · 14 Poush 2083", under an event's title.
    public static func eventDue(_ days: Int, date: String, digits: DigitScript) -> String {
        let when = switch days {
        case 0: "Today"
        case 1: "Tomorrow"
        default: "In \(digits.format(days)) days"
        }
        return "\(when) · \(date)"
    }

    // MARK: Settings and details

    public static let settingsTitle = "Settings"
    public static let numeralsLabel = "Numerals"
    public static let devanagari = "नेपाली"
    public static let latin = "Latin"
    public static let monthNamesLabel = "Month names"
    public static let nepaliNames = "नेपाली"
    public static let englishNames = "English"
    public static let eveningRemindersLabel = "New month and holiday alerts"
    public static let eventRemindersLabel = "Birthday and event alerts"
    public static let settingsFootnote = "Complications on your watch face follow these too."
    public static let remindMe = "Remind me"
    public static let reminderSet = "Reminder set"
    public static let reminderTooClose = "It's too close to remind you."
    public static let reminderNotAllowed = "Turn on notifications for NepalKit in the Watch app on iPhone."

    // MARK: Pages

    public static let todayTitle = "Today"
    public static let monthTitle = "Month"
    public static let convertTitle = "Convert"
    public static let festivalsTitle = "Festivals"
    public static let familyTitle = "Family"

    // MARK: Month

    public static let publicHoliday = "Public holiday"
    public static let festival = "Festival"
    public static let todayLabel = "Today"

    // MARK: Convert

    public static let swapLabel = "Swap"
    public static let swapHint = "Converts the other way, starting from this date."
    public static let toGregorianLabel = "BS to AD"
    public static let toBikramSambatLabel = "AD to BS"
    public static let yearLabel = "Year"
    public static let monthLabel = "Month"
    public static let dayLabel = "Day"
    public static let outsideRange = "Outside NepalKit's calendar"

    /// "today", "tomorrow", "in 31 days", "3 days ago", digits in `digits`.
    public static func relative(_ days: Int, digits: DigitScript) -> String {
        switch days {
        case 0: "today"
        case 1: "tomorrow"
        case -1: "yesterday"
        case 2...: "in \(digits.format(days)) days"
        default: "\(digits.format(-days)) days ago"
        }
    }

    // MARK: Festivals

    public static let noFestivals = "No festivals ahead in NepalKit's calendar."

    /// "days to Maghe Sankranti", under the count.
    public static func daysTo(_ name: String, days: Int) -> String {
        days == 1 ? "day to \(name)" : "days to \(name)"
    }

    /// "10 d", a short count of days for a list row.
    public static func daysShort(_ days: Int, digits: DigitScript) -> String {
        "\(digits.format(days)) d"
    }

    /// "Maghe Sankranti, in 31 days, 1 Magh", for VoiceOver.
    public static func festivalSpoken(_ name: String, days: Int, date: String) -> String {
        "\(name), \(relative(days, digits: .latin)), \(date)"
    }

    // MARK: Events

    public static let eventsHeader = "Your events"
    public static let moreFestivalsHeader = "More festivals"
    public static let noEvents = "Add birthdays and other dates in NepalKit on your Mac."

    /// How an event repeats, as the Mac's event sheet says it.
    public static func repeats(_ rule: EventRepeat, date: String) -> String {
        switch rule {
        case .never: "Once"
        case .yearlyOnDate: "Every year on \(date)"
        case .yearlyOnTithi: "Every year on the same tithi"
        case .monthlyOnTithi: "Every month on this tithi"
        }
    }

    /// "Alert 10 minutes before".
    public static func alert(minutesBefore minutes: Int) -> String {
        guard minutes > 0 else { return "Alert at the start" }
        return "Alert \(Duration.seconds(minutes * 60).formatted(.units(allowed: [.days, .hours, .minutes], width: .wide))) before"
    }

    /// "Alert 2 days before, 9 AM".
    public static func alert(daysBefore days: Int) -> String {
        switch days {
        case 0: "Alert on the day, 9 AM"
        case 1: "Alert 1 day before, 9 AM"
        default: "Alert \(days) days before, 9 AM"
        }
    }

    // MARK: Family

    public static let kathmandu = "Kathmandu"
    public static let tomorrow = "Tomorrow"
    public static let yesterday = "Yesterday"
    public static let noFamily = "Add family clocks in NepalKit on your Mac."
    public static let noCallWindow = "No hour when everyone is awake today."

    /// "Call window 13:45 to 16:45".
    public static func callWindow(from start: String, to end: String) -> String {
        "Call window \(start) to \(end)"
    }
}
