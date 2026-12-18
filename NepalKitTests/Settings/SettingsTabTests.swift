// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppKit
import Testing
@testable import NepalKit

@MainActor
struct SettingsTabTests {
    @Test func theSidebarLandsOnItsFirstRow() {
        #expect(SettingsTab.allCases == [.general, .menuBar, .calendar, .familyClocks, .updates, .privacy, .about])
        #expect(SettingsTab.allCases.first == SettingsTab.landingTab)
        #expect(SettingsTab.allCases.map(\.id) == SettingsTab.allCases)
    }

    @Test func everyTabHasItsOwnTitleAndSymbol() {
        let tabs = SettingsTab.allCases
        #expect(tabs.map(\.title) == ["General", "Menu Bar", "Calendar", "Family Clocks", "Updates", "Privacy", "About"])
        #expect(Set(tabs.map(\.symbol)).count == tabs.count)
        for tab in tabs {
            #expect(NSImage(systemSymbolName: tab.symbol, accessibilityDescription: nil) != nil, "\(tab) symbol")
        }
    }

    @Test func theSidebarGroupsEveryPageOnce() {
        #expect(SettingsTab.groups.flatMap(\.tabs) == SettingsTab.allCases)
        #expect(SettingsTab.groups.map(\.title) == ["Essentials", "Calendar", "App"])
    }

    @Test func searchFindsPagesByTheirSettings() {
        #expect(SettingsTab.groups(matching: "").count == 3)
        #expect(SettingsTab.groups(matching: "devanagari").flatMap(\.tabs) == [.general])
        #expect(SettingsTab.groups(matching: "Family").flatMap(\.tabs) == [.familyClocks])
        #expect(SettingsTab.groups(matching: "data").flatMap(\.tabs) == [.updates, .privacy])
        #expect(SettingsTab.groups(matching: "version").flatMap(\.tabs) == [.updates, .about])
        #expect(SettingsTab.groups(matching: "zzz").isEmpty)
    }
}
