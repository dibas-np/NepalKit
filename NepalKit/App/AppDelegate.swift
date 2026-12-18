// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppKit
import NepalKitCore
import NepalKitStore
import os
import UserNotifications

/// Puts the menu bar item in place once AppKit has finished launching, and
/// opens what a reminder links to.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {
    static var statusItem: StatusItemController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        Self.statusItem?.install()
        UNUserNotificationCenter.current().delegate = self
        // iCloud says a change landed elsewhere with a silent push; without it a
        // menu bar app, rarely active, would see the watch's changes late.
        if CloudSync.isEnabled() { NSApp.registerForRemoteNotifications() }
    }

    func application(_ application: NSApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        Self.syncLog.info("Registered for iCloud change pushes")
    }

    func application(_ application: NSApplication, didFailToRegisterForRemoteNotificationsWithError error: any Error) {
        Self.syncLog.error("Couldn't register for iCloud change pushes: \(error, privacy: .public)")
    }

    private static let syncLog = Logger(subsystem: Performance.subsystem, category: "Sync")

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse
    ) async {
        guard response.actionIdentifier != UNNotificationDismissActionIdentifier,
              let link = (response.notification.request.content.userInfo["link"] as? String).flatMap(URL.init(string:))
        else { return }
        await MainActor.run { _ = NSWorkspace.shared.open(link) }
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }

    /// A click on NepalKit in the Dock or in Applications, with no window open,
    /// opens the calendar on today. The link goes to this copy of the app, not
    /// whichever copy Launch Services would pick.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        guard !hasVisibleWindows, let today = BikramSambatDate.today() else { return true }
        let link = AppLink.calendar(today).url
        Task { _ = try? await NSWorkspace.shared.open([link], withApplicationAt: Bundle.main.bundleURL, configuration: .init()) }
        return false
    }

    /// NepalKit lives in the menu bar, so closing its last window, or the popover, doesn't quit it.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}
