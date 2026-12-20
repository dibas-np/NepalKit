// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation

/// The welcome screen shown on the Watch app's first launch, and only then.
public enum WatchWelcome {
    public static let seenKey = "watchWelcomeSeen"

    public static func isNeeded(in defaults: UserDefaults) -> Bool {
        !defaults.bool(forKey: seenKey)
    }

    public static func markSeen(in defaults: UserDefaults) {
        defaults.set(true, forKey: seenKey)
    }
}
