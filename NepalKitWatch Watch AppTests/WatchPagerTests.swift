// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Testing
@testable import NepalKitWatchApp

@MainActor
struct WatchPagerTests {
    @Test func everyPageLaysOut() async throws {
        let pages: [WatchNavigation.Page] = [.month, .convert, .festivals, .family, .today]
        for page in pages {
            WatchNavigation.shared.page = page
            try await Task.sleep(for: .seconds(1))
            #expect(WatchNavigation.shared.page == page)
        }
    }
}
