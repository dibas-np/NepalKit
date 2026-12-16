// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel

extension Strings {
    static let calendarTabTitle = "Calendar"
    static let updatesTabTitle = "Updates"
    static let privacyTabTitle = "Privacy"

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

    static let privacySummary = "NepalKit works offline and has no account, analytics, or telemetry."
    static let privacyNetworkLabel = "Network"
    static let privacyNetworkValue = "Update check only"
    static let privacyNetworkFootnote = "Turn off automatic checks in Updates to keep NepalKit fully offline."
    static let privacyDataLabel = "Your settings"
    static let privacyDataValue = "Stay on this Mac"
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
}
