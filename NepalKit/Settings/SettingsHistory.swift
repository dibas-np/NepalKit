// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel

/// The pages visited in Settings, for its back and forward buttons, as System
/// Settings keeps them.
struct SettingsHistory {
    private(set) var pages: [SettingsTab]
    private var index: Int

    init(start: SettingsTab = .landingTab) {
        pages = [start]
        index = 0
    }

    var current: SettingsTab { pages[index] }
    var canGoBack: Bool { index > 0 }
    var canGoForward: Bool { index < pages.count - 1 }

    /// Opens `page` from the sidebar or a link: what was ahead of here is dropped.
    mutating func visit(_ page: SettingsTab) {
        guard page != current else { return }
        pages = Array(pages[...index]) + [page]
        index = pages.count - 1
    }

    mutating func goBack() {
        if canGoBack { index -= 1 }
    }

    mutating func goForward() {
        if canGoForward { index += 1 }
    }
}
