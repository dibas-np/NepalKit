// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import os
import SwiftData

extension ModelContext {
    private static let log = Logger(subsystem: Performance.subsystem, category: "Store")

    /// Saves, logging a failure instead of dropping it.
    func saveOrLog() {
        do {
            try save()
        } catch {
            Self.log.error("Couldn't save: \(error)")
        }
    }
}
