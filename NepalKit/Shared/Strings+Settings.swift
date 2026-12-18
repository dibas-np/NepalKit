// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel

extension Strings {
    static let calendarTabTitle = "Calendar"
    static let updatesTabTitle = "Updates"
    static let privacyTabTitle = "Privacy"
    static let essentialsGroup = "Essentials"
    static let calendarGroup = "Calendar"
    static let appGroup = "App"
    static let searchSettingsPrompt = "Search settings"
    static let settingsWindowTitle = "NepalKit Settings"
    static let aboutTabTitle = "About"
    static let digitsDetail = "How numbers are written across NepalKit"
    static let monthNamesDetail = "In Nepali script, or in English letters"
    static let previewDetail = "Today, as NepalKit writes it"
    static let timeZoneDetail = "Which day is today, and the clock NepalKit shows"
    static let launchAtLoginDetail = "Opens by itself every time you turn on your Mac"
    static let labelStyleDetail = "What the menu bar shows"
    static let calendarIconDetail = "A small calendar beside the date"
    static let moonPhaseDetail = "Tonight's Moon beside the date"
    static let newDayDetail = "When the menu bar turns to the next date"
    static let holidayRemindersDetail = "The evening before a public holiday or a new month"
    static let festivalRemindersDetail = "Two mornings before the festivals you follow"
    static let birthdayRemindersDetail = "For the events you saved"
    static let callWindowDetail = "When everyone in Family Clocks is awake"
    static let dailyBriefDetail = "Today in Nepal, each morning"
    static let festivalsShownDetail = "Dashain, Tihar and the rest, on their days"
    static let holidaysShownDetail = "Days off across Nepal"
    static let automaticUpdatesDetail = "Checks once a day and asks before installing"
    static let sourceLinkDetail = "NepalKit is free and open source"

    static let newDayStartLabel = "New day starts at"
    static func newDayStartTitle(_ start: NewDayStart) -> String {
        switch start {
        case .midnight: "Midnight"
        case .sunrise: "Sunrise in Kathmandu"
        }
    }
    static let newDayStartFootnote =
        "The date always changes at midnight. With Sunrise in Kathmandu, the tithi and moon wait for dawn there, as a printed patro does."

    static let calendarWindowSection = "Calendar Window"
    static let calendarFiltersFootnote = "The same switches are in the calendar window's sidebar."

    static let privacySummary = "NepalKit works offline and has no account of its own, analytics, or telemetry."
    static let privacyNetworkLabel = "Network"
    static let privacyNetworkValue = "Update check and iCloud"
    static let privacyNetworkFootnote = "Your events, family clocks and display settings sync through your own iCloud to your other Macs and your Apple Watch. Turn off automatic checks in Updates, or iCloud for NepalKit in System Settings, to keep it offline."
    static let privacyDataLabel = "Your data"
    static let privacyDataValue = "This Mac and your iCloud"
    static let familyClocksTabTitle = "Family Clocks"
    static let familyClocksSection = "Today"
    static let familyStripFootnote = "Shaded hours are 8 AM to 10 PM where each person lives."
    static let addPersonLabel = "Add Person"
    static let youLabel = "You"
    static let personNameLabel = "Name"
    static let searchCityPrompt = "City"
    static func bestTimeToCall(_ window: String) -> String { "Best time for everyone today: \(window)" }
    static let noTimeEveryoneIsAwake = "No time today when everyone is awake."
    static let kathmandu = "Kathmandu"
    static let welcomeWindowTitle = "Welcome"
    static let welcomeTitle = "Welcome to NepalKit"
    static let welcomeSubtitle = "A few quick choices and you are set."
    static let onboardingDatesQuestion = "How should dates look?"
    static let onboardingDevanagari = "Devanagari"
    static let onboardingLatin = "Latin"
    static let onboardingCitiesQuestion = "Who do you keep time with?"
    static let onboardingCalendarQuestion = "Show your calendar events?"
    static let onboardingRemindersQuestion = "Remind you of holidays and festivals?"
    static let onboardingRemindersToggle = "Send reminders"
    static let allowCalendarLabel = "Allow Calendar"
    static let calendarAllowed = "Your calendar events will show on the Bikram Sambat calendar."
    static let onboardingDone = "Done"
    static let aboutCredits = """
        Bikram Sambat dates, festivals and public holidays come from the national Panchanga and the Home Ministry's \
        notices. Tithi, nakshatra and sun times are computed from the Sun and the Moon. Free software under the GNU GPL, \
        version 3 or later.
        """
}
