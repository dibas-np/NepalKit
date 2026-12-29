// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore

nonisolated extension Strings {
    static let festivalsWindowTitle = "Festivals"
    static let openFestivalsLabel = "Festivals"
    static let openFestivalsHelp = "Lists the festivals and holidays ahead"
    static let allFestivalsFilter = "All"
    static let holidaysFilter = "Holidays"
    static let followingFilter = "Following"
    static let festivalFilterLabel = "Show"
    static let searchFestivalsPrompt = "Search festivals"
    static let noFestivalsTitle = "No Festivals"
    static let noFestivalsFollowed = "Follow a festival to see it here."
    static let noFestivalsMatch = "No festival matches the search."
    static let followFestivalLabel = "Follow"
    static let followFestivalFootnote = "Festivals you follow appear under Following every year."
    static let yourPlanSection = "Your plan"
    static let nationalDayLabel = "National day"
    static let internationalDayLabel = "International day"
    static let festivalDataNote = "Festivals come from the national Panchanga, which NepalKit has for 2083."
    static func countdown(_ days: Int, digits: DigitScript) -> String {
        switch days {
        case 0: todayLabel
        case 1: tomorrowLabel
        default: "in \(digits.format(days)) days"
        }
    }
    static let searchCalendarPrompt = "Search or ask: next Purnima"
    static let searchResultsSection = "Results"
    static let noSearchResults = "No dates or festivals match."
    static let greetingCardSection = "Greeting card"
    static let greetingFromLabel = "From"
    static func greetingFrom(_ name: String) -> String { "From \(name)" }
    static let greetingStyleLabel = "Style"
    static let greetingStyleIllustrated = "Illustrated"
    static let greetingStyleBoldType = "Bold type"
    static let greetingSizeLabel = "Size"
    static let greetingSizeCard = "Card 4:5"
    static let greetingSizeSquare = "Square"
    static let greetingSizeStory = "Story"
    static let shareGreetingLabel = "Share Greeting"
}
