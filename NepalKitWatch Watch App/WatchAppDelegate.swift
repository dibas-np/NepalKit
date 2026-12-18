// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import NepalKitWatchSupport
import UserNotifications
import WatchKit
import WidgetKit

final class WatchAppDelegate: NSObject, WKApplicationDelegate, UNUserNotificationCenterDelegate {
    func applicationDidFinishLaunching() {
        UNUserNotificationCenter.current().delegate = self
        WatchReminderScheduler.registerCategories()
        WatchSettings.startSync {
            WidgetCenter.shared.reloadAllTimelines()
            Task { await WatchReminderScheduler.reschedule() }
        }
        // iCloud says the Mac changed events or family with a silent push.
        if WatchSyncedData.syncs { WKApplication.shared().registerForRemoteNotifications() }
        WatchSyncedData.shared.observe {
            Self.saveEventDays()
            Task { await WatchReminderScheduler.reschedule() }
        }
        Self.saveEventDays()
    }

    /// Saves the coming event days for the complications, reloading them
    /// only when the days change.
    static func saveEventDays() {
        guard let today = GregorianDate.today() else { return }
        let days = WatchEventRow.days(of: WatchSyncedData.shared.events, from: today, within: WatchReminder.horizon)
        if WatchSettings.setEventDays(days, in: WatchSettings.store) { WidgetCenter.shared.reloadAllTimelines() }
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
