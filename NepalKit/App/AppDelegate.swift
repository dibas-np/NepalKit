// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppKit
import UserNotifications

/// Puts the menu bar item in place once AppKit has finished launching, and
/// opens what a reminder links to.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {
    static var statusItem: StatusItemController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        Self.statusItem?.install()
        UNUserNotificationCenter.current().delegate = self
    }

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

    /// NepalKit lives in the menu bar, so closing its last window, or the popover, doesn't quit it.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}
