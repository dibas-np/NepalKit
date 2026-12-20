// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppKit
import Testing
@testable import NepalKit

@MainActor
struct StatusItemTests {
    @Test func aRightClickOpensTheMenu() {
        #expect(StatusItemClick(type: .rightMouseUp, modifiers: []) == .showMenu)
    }

    @Test func aControlClickOpensTheMenu() {
        #expect(StatusItemClick(type: .leftMouseUp, modifiers: .control) == .showMenu)
    }

    @Test func aPlainClickTogglesThePopover() {
        #expect(StatusItemClick(type: .leftMouseUp, modifiers: []) == .togglePopover)
        #expect(StatusItemClick(type: nil, modifiers: .command) == .togglePopover)
    }

    @Test func closingTheLastWindowDoesNotQuit() {
        #expect(AppDelegate().applicationShouldTerminateAfterLastWindowClosed(NSApplication.shared) == false)
    }

    @Test func aReopenWithAWindowShowingLeavesItToAppKit() {
        #expect(AppDelegate().applicationShouldHandleReopen(NSApplication.shared, hasVisibleWindows: true))
    }

    @Test func pushRegistrationOnlyLogs() {
        let delegate = AppDelegate()
        delegate.application(NSApplication.shared, didRegisterForRemoteNotificationsWithDeviceToken: Data([1, 2]))
        delegate.application(NSApplication.shared, didFailToRegisterForRemoteNotificationsWithError: CocoaError(.featureUnsupported))
    }
}
