// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import SwiftUI

/// A Bikram Sambat date as month, day and year menus, held to the supported range.
struct BikramSambatDatePicker: View {
    let title: String
    @Binding var date: BikramSambatDate
    let settings: DisplaySettings

    var body: some View {
        let lengths = AppData.dataset.monthLengths(for: date.year) ?? Array(repeating: 30, count: 12)
        LabeledContent(title) {
            HStack {
                Picker(Strings.monthLabel, selection: Binding(get: { date.month }, set: { month in
                    date = BikramSambatDate(year: date.year, month: month, day: min(date.day, lengths[month - 1]))
                })) {
                    ForEach(1 ... 12, id: \.self) { Text(BikramSambatDate.monthName($0, style: settings.monthNames)).tag($0) }
                }
                Picker(Strings.dayLabel, selection: Binding(get: { date.day }, set: {
                    date = BikramSambatDate(year: date.year, month: date.month, day: $0)
                })) {
                    ForEach(1 ... lengths[date.month - 1], id: \.self) { Text(settings.digits.format($0)).tag($0) }
                }
                Picker(Strings.yearLabel, selection: Binding(get: { date.year }, set: { year in
                    let length = AppData.dataset.monthLengths(for: year)?[date.month - 1] ?? date.day
                    date = BikramSambatDate(year: year, month: date.month, day: min(date.day, length))
                })) {
                    ForEach(AppData.dataset.supportedRange, id: \.self) { Text(settings.digits.format($0)).tag($0) }
                }
            }
            .labelsHidden()
            .fixedSize()
        }
    }
}
