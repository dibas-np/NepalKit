// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import SwiftUI

/// Says when the shown year is projected, or has no festival or holiday list yet.
struct MonthGridYearNotes: View {
    let model: MonthGridModel
    let settings: DisplaySettings

    var body: some View {
        let notes = model.yearNotes(digits: settings.digits)
        let spoken = model.yearNotes(digits: .latin)
        ForEach(notes.indices, id: \.self) { index in
            Text(notes[index])
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityLabel(spoken[index])
        }
    }
}
