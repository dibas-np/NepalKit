// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Observation

/// Which popover tab is showing, so the right-click menu can open it on Convert.
@MainActor
@Observable
final class PopoverNavigation {
    var destination: PopoverDestination = .today
}
