// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel

enum EventAlert: Int, CaseIterable, Identifiable {
    case none = -1
    case onTheDay = 0
    case dayBefore = 1
    case twoDaysBefore = 2
    case weekBefore = 7

    var id: Self { self }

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
