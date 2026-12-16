// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppKit
import Testing
@testable import NepalKit

@MainActor
struct SettingsTabTests {
    @Test func theSidebarLandsOnItsFirstRow() {
        #expect(SettingsTab.allCases == [.general, .menuBar, .calendar, .familyClocks, .updates, .privacy])
        #expect(SettingsTab.allCases.first == SettingsTab.landingTab)
        #expect(SettingsTab.allCases.map(\.id) == SettingsTab.allCases)
    }

    @Test func everyTabHasItsOwnTitleAndSymbol() {
        let tabs = SettingsTab.allCases
        #expect(tabs.map(\.title) == ["General", "Menu Bar", "Calendar", "Family Clocks", "Updates", "Privacy"])
        #expect(Set(tabs.map(\.symbol)).count == tabs.count)
        for tab in tabs {
            #expect(NSImage(systemSymbolName: tab.symbol, accessibilityDescription: nil) != nil, "\(tab) symbol")
        }
    }
}
