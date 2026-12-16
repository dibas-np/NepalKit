// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import SwiftUI

struct MenuBarLabel: View {
    let menuBar: MenuBarModel
    let settings: DisplaySettingsModel
    let updates: UpdateCheckModel

    var body: some View {
        let title = menuBar.title(settings: settings.settings, updateAvailable: updates.isShowingReminder)
        Group {
            if let moon = menuBar.moonPhase() {
                Text("\(Image(systemName: moon.rawValue)) \(title)")
            } else {
                Text(title)
            }
        }
        .accessibilityLabel(menuBar.spokenTitle(settings: settings.settings, updateAvailable: updates.isShowingReminder))
    }
}
