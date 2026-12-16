// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore

/// The widgets' user-facing text.
enum WidgetCopy {
    static let todayName = "Today"
    static let todayDescription = "Today's Bikram Sambat date, and what's coming up."
    static let countdownName = "Countdown"
    static let countdownDescription = "Days until a festival you choose."
    static let comingUp = "Coming up"
    static let kathmandu = "Kathmandu"
    static let beyondRange = "Calendar data ends in 2084 BS."
    static let chooseFestival = "Choose a festival"
    static let festivalParameter = "Festival"
    static let configurationTitle = "Choose a Festival"
    static let publicHoliday = "Public holiday"
    static func daysUntil(_ days: Int) -> String { days == 1 ? "day until" : "days until" }
    static func inDays(_ days: Int, digits: DigitScript) -> String {
        switch days {
        case 0: "Today"
        case 1: "Tomorrow"
        default: "in \(digits.format(days)) days"
        }
    }
}
