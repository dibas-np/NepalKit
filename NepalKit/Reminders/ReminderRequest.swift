// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation

enum ReminderCategory: String, CaseIterable {
    case month
    case festivals
    case birthdays
    case family
    case brief

    var identifier: String { "nepalkit.\(rawValue)" }
}

struct ReminderRequest: Equatable, Identifiable {
    let id: String
    let title: String
    let body: String
    let fireDate: Date
    let category: ReminderCategory
    let isTimeSensitive: Bool
    let link: URL
}

protocol ReminderScheduling: AnyObject {
    func isAuthorized() async -> Bool?
    func requestAuthorization() async -> Bool
    func replace(with requests: [ReminderRequest]) async
}
