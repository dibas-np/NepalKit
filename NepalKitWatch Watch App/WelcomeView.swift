// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import NepalKitWatchSupport
import SwiftUI

/// The first launch: today's date, what the app is for, and Continue.
struct WelcomeView: View {
    let onContinue: () -> Void

    var body: some View {
        ScrollView {
            VStack {
                if let today = BikramSambatDate.today() {
                    Text(DisplaySettings.watch.digits.format(today.day))
                        .font(.largeTitle.bold())
                        .foregroundStyle(.red)
                        .accessibilityHidden(true)
                }
                Text(WatchDayCopy.welcomeTitle)
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Text(WatchDayCopy.welcomeBody)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Button(WatchDayCopy.continueLabel, action: onContinue)
                    .buttonStyle(.glassProminent)
            }
            .multilineTextAlignment(.center)
        }
    }
}

#Preview("Welcome") { WelcomeView {} }
