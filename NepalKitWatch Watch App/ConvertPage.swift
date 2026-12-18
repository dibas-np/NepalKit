// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import NepalKitWatchSupport
import SwiftUI

/// Day, month and year wheels the Digital Crown spins, and the date in the other calendar.
/// A tap on a wheel gives it the crown; the day wheel has it first.
struct ConvertPage: View {
    private enum Wheel { case day, month, year }

    @State private var conversion = WatchConversion(today: GregorianDate.today() ?? GregorianDate(year: 2026, month: 12, day: 16))

    @AppStorage(WatchSettings.digitsKey, store: WatchSettings.store) private var digits = ""
    @AppStorage(WatchSettings.monthNamesKey, store: WatchSettings.store) private var monthNames = ""

    @FocusState private var focusedWheel: Wheel?

    private var settings: DisplaySettings { WatchSettings.display(digits: digits, monthNames: monthNames) }

    var body: some View {
        VStack {
            HStack(spacing: 2) {
                ConvertWheel(
                    title: WatchDayCopy.dayLabel, values: Array(1 ... conversion.dayCount()),
                    selection: Binding(get: { conversion.day }, set: { conversion.setDay($0) })
                ) { settings.digits.format($0) }
                .focused($focusedWheel, equals: .day)
                ConvertWheel(
                    title: WatchDayCopy.monthLabel, values: Array(1 ... 12),
                    selection: Binding(get: { conversion.month }, set: { conversion.setMonth($0) })
                ) { conversion.monthName($0, settings: settings) }
                .focused($focusedWheel, equals: .month)
                ConvertWheel(
                    title: WatchDayCopy.yearLabel, values: Array(conversion.years()),
                    selection: Binding(get: { conversion.year }, set: { conversion.setYear($0) })
                ) { settings.digits.format($0) }
                .focused($focusedWheel, equals: .year)
            }
            ConvertAnswer(answer: GregorianDate.today().flatMap { conversion.answer(today: $0, settings: settings) })
            Button(WatchDayCopy.swapLabel, systemImage: "arrow.up.arrow.down") {
                conversion.swap()
            }
            .buttonStyle(.glass)
            .accessibilityHint(WatchDayCopy.swapHint)
        }
        .defaultFocus($focusedWheel, .day)
        .navigationTitle(conversion.direction == .toGregorian ? WatchDayCopy.toGregorianLabel : WatchDayCopy.toBikramSambatLabel)
    }
}

private struct ConvertWheel: View {
    let title: String
    let values: [Int]
    @Binding var selection: Int
    let label: (Int) -> String

    var body: some View {
        Picker(title, selection: $selection) {
            ForEach(values, id: \.self) { value in
                Text(label(value)).tag(value)
            }
        }
        .pickerStyle(.wheel)
        .labelsHidden()
        .accessibilityLabel(title)
    }
}

private struct ConvertAnswer: View {
    let answer: WatchConversion.Answer?

    var body: some View {
        VStack {
            if let answer {
                Text(answer.text)
                    .font(.headline)
                Text(answer.relative)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                Text(WatchDayCopy.outsideRange)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .multilineTextAlignment(.center)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(answer?.spoken ?? WatchDayCopy.outsideRange)
    }
}
