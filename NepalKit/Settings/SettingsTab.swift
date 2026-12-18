// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import SwiftUI

enum SettingsTab: String, CaseIterable, Identifiable {
    case general
    case menuBar
    case calendar
    case familyClocks
    case updates
    case privacy
    case about

    var id: Self { self }

    var title: String {
        switch self {
        case .general: Strings.generalTabTitle
        case .menuBar: Strings.menuBarTabTitle
        case .calendar: Strings.calendarTabTitle
        case .familyClocks: Strings.familyClocksTabTitle
        case .updates: Strings.updatesTabTitle
        case .privacy: Strings.privacyTabTitle
        case .about: Strings.aboutTabTitle
        }
    }

    var symbol: String {
        switch self {
        case .general: Symbols.general.rawValue
        case .menuBar: Symbols.menuBar.rawValue
        case .calendar: Symbols.calendar.rawValue
        case .familyClocks: Symbols.family.rawValue
        case .updates: Symbols.update.rawValue
        case .privacy: Symbols.privacy.rawValue
        case .about: Symbols.about.rawValue
        }
    }

    static let landingTab: SettingsTab = .general

    /// Words a search for this page should find, beyond its title.
    var keywords: [String] {
        switch self {
        case .general: ["numerals", "digits", "Devanagari", "month names", "time zone", "Nepal Time", "login", "startup", "Siri"]
        case .menuBar: ["label", "format", "tithi", "moon", "reminders", "holidays", "festivals", "birthdays"]
        case .calendar: ["Apple Calendar", "calendars", "new day", "week", "events"]
        case .familyClocks: ["family", "clocks", "time zones", "call"]
        case .updates: ["update", "version", "Sparkle", "data"]
        case .privacy: ["privacy", "data", "location", "iCloud"]
        case .about: ["version", "source", "licence", "credits"]
        }
    }

    /// A heading in the sidebar and the pages under it.
    struct Group: Identifiable {
        let title: String
        let tabs: [SettingsTab]
        var id: String { title }
    }

    static let groups = [
        Group(title: Strings.essentialsGroup, tabs: [.general, .menuBar]),
        Group(title: Strings.calendarGroup, tabs: [.calendar, .familyClocks]),
        Group(title: Strings.appGroup, tabs: [.updates, .privacy, .about]),
    ]

    /// The sidebar's groups, keeping only pages whose title or keywords match `search`.
    static func groups(matching search: String) -> [Group] {
        let query = search.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return groups }
        return groups.compactMap { group in
            let tabs = group.tabs.filter { tab in
                ([tab.title] + tab.keywords).contains { $0.localizedStandardContains(query) }
            }
            return tabs.isEmpty ? nil : Group(title: group.title, tabs: tabs)
        }
    }
}
