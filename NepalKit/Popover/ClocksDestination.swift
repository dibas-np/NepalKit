// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import NepalKitStore
import SwiftData
import SwiftUI

struct ClocksDestination: View {
    let clock: ClockModel
    let digits: DigitScript
    var family: FamilyClocksModel?

    var body: some View {
        GlassEffectContainer(spacing: 12) {
            VStack(alignment: .leading, spacing: 12) {
                ClockList(clock: clock, digits: digits)
                if let family, !family.members.isEmpty {
                    FamilyClockList(family: family, clock: clock)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct FamilyClockList: View {
    let family: FamilyClocksModel
    let clock: ClockModel

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(family.members, id: \.persistentModelID) { member in
                let reading = FamilyClocksModel.clock(for: member.timeZone, now: clock.now, reference: clock.timeZone)
                HStack {
                    VStack(alignment: .leading) {
                        Text(member.name)
                        Text(member.city).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    VStack(alignment: .trailing) {
                        Text(reading.time).monospacedDigit()
                        if let day = reading.day {
                            Text(day).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let window = family.bestWindow(now: clock.now, reference: clock.timeZone) {
                Text(Strings.bestTimeToCall(FamilyClocksModel.windowText(window, in: clock.timeZone)))
                    .font(.callout)
                    .foregroundStyle(.secondary)
            } else {
                Text(Strings.noTimeEveryoneIsAwake)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassEffect(in: .rect(cornerRadius: 14))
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
