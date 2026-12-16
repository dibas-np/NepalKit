// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import SwiftUI

struct CalendarToolbar: ToolbarContent {
    let model: CalendarWindowModel

    var body: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            ControlGroup {
                Button(Strings.previousMonthLabel, systemImage: Symbols.previousMonth.rawValue, action: model.grid.showPreviousMonth)
                    .disabled(!model.grid.canShowPreviousMonth)
                    .keyboardShortcut(.leftArrow, modifiers: .command)
                Button(Strings.todayLabel) { model.showToday(now: .now) }
                    .help(Strings.showTodayHelp)
                    .keyboardShortcut("t", modifiers: .command)
                Button(Strings.nextMonthLabel, systemImage: Symbols.nextMonth.rawValue, action: model.grid.showNextMonth)
                    .disabled(!model.grid.canShowNextMonth)
                    .keyboardShortcut(.rightArrow, modifiers: .command)
            }
        }
        ToolbarItem(placement: .primaryAction) {
            Button(Strings.dayDetailsLabel, systemImage: Symbols.inspector.rawValue) {
                model.showsInspector.toggle()
            }
            .help(Strings.dayDetailsHelp)
        }
    }
}
