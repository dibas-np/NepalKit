// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitWatchSupport
import UserNotifications

/// Sets the Watch's own reminders with the system, replacing the last set.
enum WatchReminderScheduler {
    static let openMonthAction = "nepalkit.open-month"

    /// The Month, Festivals and Birthdays groups, each with Open month.
    static func registerCategories() {
        let open = UNNotificationAction(identifier: openMonthAction, title: WatchDayCopy.openMonth, options: .foreground)
        let categories = WatchReminder.Category.allCases.map {
            UNNotificationCategory(identifier: $0.identifier, actions: [open], intentIdentifiers: [])
        }
        UNUserNotificationCenter.current().setNotificationCategories(Set(categories))
    }

    /// Asks once, from the welcome screen.
    static func requestPermission() async {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
    }

    /// The fingerprint of the plan last set, under this key.
    static let planKey = "watchReminderPlan"

    /// Replaces the pending Watch reminders with the coming weeks', when allowed.
    /// Most times the app comes forward the same reminders are already set, and
    /// they're left alone rather than removed and added again one by one.
    static func reschedule(now: Date = .now) async {
        let center = UNUserNotificationCenter.current()
        guard await center.notificationSettings().authorizationStatus == .authorized else { return }
        let plan = WatchSettings.remindsMonthsAndHolidays(in: .standard)
            ? WatchReminder.plan(now: now, settings: WatchSettings.display(in: .standard)) : []
        let fingerprint = WatchReminder.fingerprint(of: plan)
        let pending = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(WatchReminder.idPrefix) }
        if Set(pending) == Set(plan.map(\.id)), UserDefaults.standard.string(forKey: planKey) == fingerprint { return }
        center.removePendingNotificationRequests(withIdentifiers: pending)
        for reminder in plan {
            await add(reminder)
        }
        UserDefaults.standard.set(fingerprint, forKey: planKey)
    }

    /// Sets a reminder before `row`, asking first if needed; says what happened.
    static func remind(_ row: WatchFestivalRow) async -> String {
        guard let reminder = WatchReminder.festival(row, now: .now) else { return WatchDayCopy.reminderTooClose }
        await requestPermission()
        guard await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .authorized else {
            return WatchDayCopy.reminderNotAllowed
        }
        await add(reminder)
        return WatchDayCopy.reminderSet
    }

    private static func add(_ reminder: WatchReminder) async {
        let content = UNMutableNotificationContent()
        content.title = reminder.title
        content.body = reminder.body
        content.categoryIdentifier = reminder.category.identifier
        content.threadIdentifier = reminder.category.identifier
        content.sound = .default
        let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: reminder.fireDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
        try? await UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: reminder.id, content: content, trigger: trigger))
    }
}
