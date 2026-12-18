// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppKit
import Testing
@testable import NepalKit

@MainActor
struct SettingsTabTests {
    @Test func theSidebarLandsOnItsFirstRow() {
        #expect(SettingsTab.allCases == [.general, .menuBar, .calendar, .familyClocks, .siri, .updates, .privacy, .about])
        #expect(SettingsTab.allCases.first == SettingsTab.landingTab)
        #expect(SettingsTab.allCases.map(\.id) == SettingsTab.allCases)
    }

    @Test func everyTabHasItsOwnTitleAndSymbol() {
        let tabs = SettingsTab.allCases
        #expect(tabs.map(\.title) == [
            "General", "Menu Bar", "Calendar", "Family Clocks", "Siri & Shortcuts", "Updates", "Privacy", "About",
        ])
        #expect(Set(tabs.map(\.symbol)).count == tabs.count)
        for tab in tabs {
            #expect(NSImage(systemSymbolName: tab.symbol, accessibilityDescription: nil) != nil, "\(tab) symbol")
        }
    }

    @Test func theSidebarGroupsEveryPageOnce() {
        #expect(SettingsTab.groups.flatMap(\.tabs) == SettingsTab.allCases)
        #expect(SettingsTab.groups.map(\.id) == [.general, .calendar, .siri, .updates])
    }

    @Test func searchFindsPagesByTheirSettings() {
        #expect(SettingsTab.groups(matching: "").count == 4)
        #expect(SettingsTab.groups(matching: "devanagari").flatMap(\.tabs) == [.general])
        #expect(SettingsTab.groups(matching: "Family").flatMap(\.tabs) == [.familyClocks])
        #expect(SettingsTab.groups(matching: "reminders").flatMap(\.tabs) == [.calendar])
        #expect(SettingsTab.groups(matching: "Siri").flatMap(\.tabs) == [.siri])
        #expect(SettingsTab.groups(matching: "version").flatMap(\.tabs) == [.updates, .about])
        #expect(SettingsTab.groups(matching: "zzz").isEmpty)
    }

    @Test func backAndForwardRetraceThePagesVisited() {
        var history = SettingsHistory()
        #expect(history.current == .general && !history.canGoBack && !history.canGoForward)
        history.visit(.calendar)
        history.visit(.calendar)
        history.visit(.about)
        #expect(history.pages == [.general, .calendar, .about])
        history.goBack()
        #expect(history.current == .calendar && history.canGoForward)
        history.goBack()
        history.goBack()
        #expect(history.current == .general)
        history.goForward()
        history.visit(.privacy)
        #expect(history.pages == [.general, .calendar, .privacy] && !history.canGoForward)
        history.goForward()
        #expect(history.current == .privacy)
    }
}
