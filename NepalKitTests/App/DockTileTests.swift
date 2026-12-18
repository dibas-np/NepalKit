// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppKit
import Foundation
import NepalKitCore
import Testing
@testable import NepalKit

@MainActor
struct DockTileTests {
    @Test func theDockShowsTodayInNepali() throws {
        // 06:00 UTC on 16 December 2026 is 1 Poush 2083 in Nepal.
        let face = try #require(DockTile.face(now: try TestDates.utc(2026, 12, 16, 6, 0), timeZone: .nepal, in: AppData.dataset))
        #expect(face.month == "पुस")
        #expect(face.day == "१")
        // 03:00 UTC is still the 15th in New York: the last of Mangsir, which has 29 days.
        let newYork = try #require(TimeZone(identifier: "America/New_York"))
        #expect(DockTile.face(now: try TestDates.utc(2026, 12, 16, 3, 0), timeZone: newYork, in: AppData.dataset)?.day == "२९")
        #expect(DockTile.face(now: .distantPast, timeZone: .nepal, in: AppData.dataset) == nil)
    }

    @Test func theIconIsDrawnAtFullSize() {
        let image = DockTile.image(month: "पुस", day: "१")
        #expect(image.size == NSSize(width: 1024, height: 1024))
        #expect(image.cgImage(forProposedRect: nil, context: nil, hints: nil) != nil)
    }
}
