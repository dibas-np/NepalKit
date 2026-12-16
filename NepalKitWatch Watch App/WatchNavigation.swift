// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Observation

/// Which page the Watch app shows, so a notification can open the Month page.
@MainActor
@Observable
final class WatchNavigation {
    enum Page: Hashable {
        case today, month, convert, festivals, family
    }

    static let shared = WatchNavigation()

    var page = Page.today
}
