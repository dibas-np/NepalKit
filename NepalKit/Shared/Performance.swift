// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import os

nonisolated enum Performance {
    static let subsystem = "com.dibas.NepalKit.NepalKit"
    static let log = Logger(subsystem: subsystem, category: "Performance")
    static let signposter = OSSignposter(subsystem: subsystem, category: .pointsOfInterest)

    static func measure<T>(_ name: StaticString, _ work: () throws -> T) rethrows -> T {
        try signposter.withIntervalSignpost(name) { try work() }
    }

    static func measure<T>(_ name: StaticString, _ work: () async throws -> T) async rethrows -> T {
        let state = signposter.beginInterval(name)
        defer { signposter.endInterval(name, state) }
        return try await work()
    }
}
