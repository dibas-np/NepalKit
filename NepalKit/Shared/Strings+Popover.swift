// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore

nonisolated extension Strings {
    static let clocksLabel = "Clocks"
    static let starPrompt = "Enjoying NepalKit? It's free and open source. A GitHub star helps other people find it."
    static let starLabel = "Star on GitHub"
    static let notNowLabel = "Not now"
    static let comingUpLabel = "Coming up"
    static let festivalLabel = "Festival"
    static let kathmanduSunriseLabel = "Kathmandu sunrise"
    static let nepalTimeOffset = "UTC+5:45"
    static let copyTodayLabel = "Copy Today's Date"
    static let copyTodayHelp = "Copies today's Bikram Sambat date"
    static let yourMacIsOnNepalTime = "Your Mac is set to Nepal Time."
    static func todayCaption(weekday: String?, isNight: Bool, inNepal: Bool) -> String {
        let place = inNepal ? "in Nepal" : nil
        guard let weekday else { return [todayLabel, place].compactMap { $0 }.joined(separator: " ") }
        if isNight { return [weekday, "night", place].compactMap { $0 }.joined(separator: " ") }
        return "\(weekday) \(weekdaySeparator) " + [todayLabel, place].compactMap { $0 }.joined(separator: " ")
    }
    static func sunTimes(sunrise: String, sunset: String) -> String {
        "\(kathmanduSunriseLabel) \(sunrise) \(weekdaySeparator) sunset \(sunset)"
    }
    static func monthBegins(_ month: String) -> String { "\(month) begins" }
    static func daysAway(_ days: Int, digits: DigitScript) -> String {
        days == 1 ? "\(digits.format(1)) day" : "\(digits.format(days)) days"
    }
    static func beginsAtMidnight(_ name: String, hours: Int, minutes: Int, digits: DigitScript) -> String {
        let left = hours > 0 ? "\(digits.format(hours)) h \(digits.format(minutes)) m" : "\(digits.format(minutes)) m"
        return "\(name) begins at midnight \(weekdaySeparator) in \(left)"
    }
}
