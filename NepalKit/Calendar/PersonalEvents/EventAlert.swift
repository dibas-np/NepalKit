// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel

/// When a personal event's reminder comes, at 9 AM Nepal Time.
enum EventAlert: Int, CaseIterable, Identifiable {
    case none = -1
    case onTheDay = 0
    case dayBefore = 1
    case twoDaysBefore = 2
    case weekBefore = 7

    var id: Self { self }

    /// Days before the date, or nil for no alert.
    var daysBefore: Int? { self == .none ? nil : rawValue }

    init(daysBefore: Int?) {
        self = daysBefore.flatMap(EventAlert.init(rawValue:)) ?? .none
    }

    var title: String {
        switch self {
        case .none: Strings.alertNone
        case .onTheDay: Strings.alertOnTheDay
        case .dayBefore: Strings.alertDayBefore
        case .twoDaysBefore: Strings.alertTwoDaysBefore
        case .weekBefore: Strings.alertWeekBefore
        }
    }
}
