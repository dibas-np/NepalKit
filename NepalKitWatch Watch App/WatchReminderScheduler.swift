// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitWatchSupport
import UserNotifications

enum WatchReminderScheduler {
    static let openMonthAction = "nepalkit.open-month"

    static func registerCategories() {
        let open = UNNotificationAction(identifier: openMonthAction, title: WatchDayCopy.openMonth, options: .foreground)
        let categories = WatchReminder.Category.allCases.map {
            UNNotificationCategory(identifier: $0.identifier, actions: [open], intentIdentifiers: [])
        }
        UNUserNotificationCenter.current().setNotificationCategories(Set(categories))
    }

    static func requestPermission() async {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
    }

    static let planKey = "watchReminderPlan"

    private static var rescheduling: Task<Void, Never>?

    /// Replaces the planned reminders. Each run waits for the one before, so
    /// a burst of iCloud changes can't remove what a later run just added.
    static func reschedule(now: Date = .now) async {
        let previous = rescheduling
        let run = Task {
            await previous?.value
            await replacePlan(now: now)
        }
        rescheduling = run
        await run.value
    }

    private static func replacePlan(now: Date) async {
        let center = UNUserNotificationCenter.current()
        guard await center.notificationSettings().authorizationStatus == .authorized else { return }
        let store = WatchSettings.store
        let plan = WatchReminder.plan(
            now: now, settings: WatchSettings.current, remindsMonthsAndHolidays: WatchSettings.remindsMonthsAndHolidays(in: store),
            events: WatchSettings.remindsEvents(in: store) ? WatchSyncedData.shared.events : []
        )
        let fingerprint = WatchReminder.fingerprint(of: plan)
        let pending = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(WatchReminder.idPrefix) }
        if Set(pending) == Set(plan.map(\.id)), UserDefaults.standard.string(forKey: planKey) == fingerprint { return }
        center.removePendingNotificationRequests(withIdentifiers: pending)
        for reminder in plan {
            await add(reminder)
        }
        UserDefaults.standard.set(fingerprint, forKey: planKey)
    }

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
