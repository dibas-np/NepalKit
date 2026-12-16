// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppKit

/// Puts the menu bar item in place once AppKit has finished launching.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    static var statusItem: StatusItemController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        Self.statusItem?.install()
    }

    /// NepalKit lives in the menu bar, so closing its last window, or the popover, doesn't quit it.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}
