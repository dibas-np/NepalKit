// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppKit

/// What a click on the menu bar item does: a right-click or control-click
/// opens the menu, any other click toggles the popover.
enum StatusItemClick: Equatable {
    case showMenu
    case togglePopover

    init(type: NSEvent.EventType?, modifiers: NSEvent.ModifierFlags) {
        self = type == .rightMouseUp || modifiers.contains(.control) ? .showMenu : .togglePopover
    }
}
