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

    var id: Self { self }

    var title: String {
        switch self {
        case .general: Strings.generalTabTitle
        case .menuBar: Strings.menuBarTabTitle
        case .calendar: Strings.calendarTabTitle
        case .familyClocks: Strings.familyClocksTabTitle
        case .updates: Strings.updatesTabTitle
        case .privacy: Strings.privacyTabTitle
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
        }
    }

    static let landingTab: SettingsTab = .general
}
