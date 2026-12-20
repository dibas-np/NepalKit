// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore

nonisolated extension Strings {
    static let calendarWindowTitle = "Calendar"
    static let openCalendarLabel = "Open Calendar"
    static let openCalendarHelp = "Opens the calendar in its own window"
    static let calendarSidebarSection = "NepalKit"
    static let festivalsLabel = "Festivals"
    static let publicHolidaysLabel = "Public holidays"
    static let todayInNepalLabel = "Today in Nepal"
    static let dayDetailsLabel = "Day Details"
    static let dayDetailsHelp = "Shows or hides the selected day's details"
    static let selectADay = "Select a day to see its details."
    static let tithiLabel = "Tithi"
    static let nakshatraLabel = "Nakshatra"
    static let sunriseLabel = "Sunrise"
    static let sunsetLabel = "Sunset"
    static let kathmanduSection = "In Kathmandu"
    static let kathmanduFootnote = "At Kathmandu sunrise, in Nepal Time. NepalKit computes these from the Sun and Moon, so a tithi can differ by a day from the printed Panchanga when it changes near sunrise."
    static let observancesSection = "Festivals and holidays"
    static func moreChips(_ count: Int, digits: DigitScript) -> String { "+\(digits.format(count)) more" }
    static let fromCalendarSection = "From Calendar"
    static let allDay = "All day"
    static let showCalendarEvents = "Show Calendar Events…"
    static let calendarEventsInvitation = "See your Apple Calendar events on the Bikram Sambat grid. They stay on this Mac."
    static let calendarAccessDenied = "NepalKit can't read your calendars. You can allow it in Privacy & Security."
    static let openPrivacySettings = "Open Privacy Settings"
    static let noCalendars = "No calendars"
    static let dayEventsSection = "Calendar"
    static let dayViewLabel = "Day"
    static let weekViewLabel = "Week"
    static let monthViewLabel = "Month"
    static let yearViewLabel = "Year"
    static let viewModeLabel = "View"
    static let previousLabel = "Previous"
    static let nextLabel = "Next"
    static let openMonthHint = "Opens this month"
    static func hourLabel(_ hour: Int, digits: DigitScript) -> String {
        let twelve = hour % 12 == 0 ? 12 : hour % 12
        return "\(digits.format(twelve)) \(hour < 12 ? "AM" : "PM")"
    }
    static func miniMonthStart(_ start: GregorianDate, digits: DigitScript) -> String {
        "from \(GregorianDate.monthName(start.month).prefix(3)) \(digits.format(start.day))"
    }
    static func yearProgress(day: Int, of total: Int, daysLeft: Int, year: Int, digits: DigitScript) -> String {
        "Today is day \(digits.format(day)) of \(digits.format(total)) in \(digits.format(year)) · \(digits.format(daysLeft)) \(daysLeft == 1 ? "day" : "days") to the new year"
    }
    static let dayOfYearLabel = "Day of the year"
    static func dayOfYear(_ day: Int, of total: Int, digits: DigitScript) -> String { "\(digits.format(day)) of \(digits.format(total))" }
    static let daysToNewYearLabel = "Days to the new year"
    static let shareDayLabel = "Share as Image"
}
