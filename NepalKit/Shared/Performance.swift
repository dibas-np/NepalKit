// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import os

/// Where NepalKit marks its work for Instruments: signpost intervals under
/// Points of Interest, and a log for what is worth a line. Signposts cost
/// next to nothing unless something is recording. Names, titles and phone
/// numbers stay out of both.
nonisolated enum Performance {
    static let subsystem = "com.dibas.NepalKit.NepalKit"
    static let log = Logger(subsystem: subsystem, category: "Performance")
    static let signposter = OSSignposter(subsystem: subsystem, category: .pointsOfInterest)

    /// Runs `work` inside a signpost interval named `name`.
    static func measure<T>(_ name: StaticString, _ work: () throws -> T) rethrows -> T {
        try signposter.withIntervalSignpost(name) { try work() }
    }

    /// Runs async `work` inside a signpost interval named `name`.
    static func measure<T>(_ name: StaticString, _ work: () async throws -> T) async rethrows -> T {
        let state = signposter.beginInterval(name)
        defer { signposter.endInterval(name, state) }
        return try await work()
    }
}
