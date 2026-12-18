// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppKit

/// NepalKit lives in the menu bar, but while a full window such as the calendar
/// is open it becomes a regular app, with a Dock icon, ⌘-Tab and its menus.
@MainActor
final class DockPresence {
    static let shared = DockPresence()

    private var openWindows = 0
    private let setPolicy: (NSApplication.ActivationPolicy) -> Void

    /// The Dock shows the bundle's icon when the app becomes regular, so the
    /// dated tile drawn at launch is drawn again then.
    init(setPolicy: @escaping (NSApplication.ActivationPolicy) -> Void = { policy in
        NSApp.setActivationPolicy(policy)
        if policy == .regular { NSApp.dockTile.display() }
    }) {
        self.setPolicy = setPolicy
    }

    func windowOpened() {
        openWindows += 1
        if openWindows == 1 { setPolicy(.regular) }
    }

    func windowClosed() {
        guard openWindows > 0 else { return }
        openWindows -= 1
        if openWindows == 0 { setPolicy(.accessory) }
    }
}
