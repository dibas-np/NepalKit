// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import SwiftUI
import Testing
@testable import NepalKit

@MainActor
struct PopoverDestinationTests {
    @Test func theTabsAreTodayMonthConvertAndClocks() {
        #expect(PopoverDestination.allCases.map(\.title) == ["Today", "Month", Strings.converterLabel, "Clocks"])
    }

    @Test func destinationTitlesAreDistinct() {
        let titles = PopoverDestination.allCases.map(\.title)
        #expect(Set(titles).count == titles.count)
    }
}
