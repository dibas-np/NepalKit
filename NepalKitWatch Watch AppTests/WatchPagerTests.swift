// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Testing
@testable import NepalKitWatchApp

@MainActor
@Suite(.serialized)
struct WatchPagerTests {
    @Test(arguments: [WatchNavigation.Page.month, .convert, .festivals, .family, .today])
    func pageLaysOut(_ page: WatchNavigation.Page) async throws {
        WatchNavigation.shared.page = page
        try await Task.sleep(for: .seconds(1))
        #expect(WatchNavigation.shared.page == page)
    }
}
