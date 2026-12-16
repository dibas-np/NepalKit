// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppKit
import Testing
@testable import NepalKit

@MainActor
struct DockPresenceTests {
    @Test func theAppIsRegularOnlyWhileAWindowIsOpen() {
        var policies: [NSApplication.ActivationPolicy] = []
        let presence = DockPresence { policies.append($0) }
        presence.windowOpened()
        presence.windowOpened()
        presence.windowClosed()
        #expect(policies == [.regular])
        presence.windowClosed()
        #expect(policies == [.regular, .accessory])
    }

    @Test func anUnmatchedCloseChangesNothing() {
        var policies: [NSApplication.ActivationPolicy] = []
        let presence = DockPresence { policies.append($0) }
        presence.windowClosed()
        #expect(policies.isEmpty)
    }
}
