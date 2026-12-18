// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitWatchSupport
import UserNotifications
import WatchKit
import WidgetKit

/// Registers the notification groups, starts settings sync, and opens the
/// Month page from a reminder.
final class WatchAppDelegate: NSObject, WKApplicationDelegate, UNUserNotificationCenterDelegate {
    func applicationDidFinishLaunching() {
        UNUserNotificationCenter.current().delegate = self
        WatchReminderScheduler.registerCategories()
        WatchSettings.startSync {
            WidgetCenter.shared.reloadAllTimelines()
            Task { await WatchReminderScheduler.reschedule() }
        }
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse
    ) async {
        await MainActor.run { WatchNavigation.shared.page = .month }
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
