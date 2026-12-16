// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import NepalKitStore
import SwiftUI

/// The festival's date as a card under Siri's answer.
struct FestivalSnippet: View {
    let name: String
    let countdown: UpcomingObservance
    let settings: DisplaySettings

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(countdown.festivals.first { $0.english == name }?.name(style: settings.monthNames) ?? name)
                .font(.headline)
            Text(countdown.date.formatted(settings))
                .font(.title2)
                .bold()
                .foregroundStyle(Color.today)
            Text(countdown.gregorian.formatted(digits: settings.digits))
                .foregroundStyle(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
