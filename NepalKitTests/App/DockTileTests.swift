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
        let face = try #require(DockTile.face(now: try TestDates.utc(2026, 12, 16, 6, 0), timeZone: .nepal, in: AppData.dataset))
        #expect(face.month == "पुस")
        #expect(face.day == "१")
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
