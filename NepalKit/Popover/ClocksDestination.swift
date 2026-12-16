// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import SwiftUI

struct ClocksDestination: View {
    let clock: ClockModel
    let digits: DigitScript

    var body: some View {
        GlassEffectContainer(spacing: 12) {
            ClockList(clock: clock, digits: digits)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct ClockList: View {
    let clock: ClockModel
    let digits: DigitScript

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ClockRow(label: clock.headerClockLabel, time: clock.headerTimeString(digits: digits),
                     spokenTime: clock.headerTimeString(digits: .latin))
            if clock.showsSecondaryClock {
                ClockRow(label: clock.secondaryClockLabel, time: clock.secondaryTimeString(digits: digits),
                         spokenTime: clock.secondaryTimeString(digits: .latin))
            } else {
                Text(Strings.yourMacIsOnNepalTime)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

private struct ClockRow: View {
    let label: String
    let time: String
    let spokenTime: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(time)
                .font(.largeTitle)
                .bold()
                .monospacedDigit()
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassEffect(in: .rect(cornerRadius: 14))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(label): \(spokenTime)")
    }
}
