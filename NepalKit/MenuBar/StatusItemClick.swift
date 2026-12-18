// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppKit

enum StatusItemClick: Equatable {
    case showMenu
    case togglePopover

    init(type: NSEvent.EventType?, modifiers: NSEvent.ModifierFlags) {
        self = type == .rightMouseUp || modifiers.contains(.control) ? .showMenu : .togglePopover
    }
}
