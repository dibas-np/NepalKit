// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import SwiftUI
import Testing
@testable import NepalKit

@MainActor
struct CalendarMonthLayoutTests {
    @Test(arguments: [2082, 2083, 2084])
    func theMonthFitsTheSmallestWindow(year: Int) {
        let model = CalendarWindowModel(grid: MonthGridModel(now: AppData.previewInstant))
        model.open(BikramSambatDate(year: year, month: 1, day: 1))
        let settings = DisplaySettings(digits: .latin, monthNames: .transliterated)
        let host = NSHostingController(rootView: CalendarMonthView(model: model, settings: settings))

        #expect(model.grid.shown.year == year)
        #expect(host.sizeThatFits(in: .zero).height < 520)
    }
}
