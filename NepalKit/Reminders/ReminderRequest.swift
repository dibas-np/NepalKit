// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation

/// The kinds of reminder, each with its own notification category.
enum ReminderCategory: String, CaseIterable {
    case month
    case festivals
    case birthdays
    case family
    case brief

    var identifier: String { "nepalkit.\(rawValue)" }
}

/// One notification NepalKit will post.
struct ReminderRequest: Equatable, Identifiable {
    let id: String
    let title: String
    let body: String
    let fireDate: Date
    let category: ReminderCategory
    /// Breaks through Focus: only a birthday on the day.
    let isTimeSensitive: Bool
    let link: URL
}

/// Where reminders go: the system's notifications in the app, a fake in tests.
protocol ReminderScheduling: AnyObject {
    /// Whether the person has been asked yet; nil when they haven't.
    func isAuthorized() async -> Bool?
    func requestAuthorization() async -> Bool
    /// Replaces every reminder NepalKit has pending with `requests`.
    func replace(with requests: [ReminderRequest]) async
}
