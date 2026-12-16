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
    static let kathmanduFootnote = "At Kathmandu sunrise, in Nepal Time. Computed from the Sun and Moon, so a tithi can differ by a day from the printed Panchanga when it changes near sunrise."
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
}
