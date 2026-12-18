// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import NepalKitWatchSupport
import SwiftUI

/// Months around today, one after another: the Digital Crown scrolls them.
struct MonthPage: View {
    @State private var months: [WatchMonth] = []
    @State private var shown: Int?
    @AppStorage(WatchSettings.digitsKey, store: WatchSettings.store) private var digits = ""
    @AppStorage(WatchSettings.monthNamesKey, store: WatchSettings.store) private var monthNames = ""

    var body: some View {
        ScrollView {
            LazyVStack {
                ForEach(months) { month in
                    WatchMonthGrid(month: month)
                }
            }
            .scrollTargetLayout()
            .scenePadding(.minimum, edges: .horizontal)
        }
        .scrollPosition(id: $shown, anchor: .top)
        .navigationTitle(WatchDayCopy.monthTitle)
        .onAppear(perform: load)
        .onChange(of: digits, load)
        .onChange(of: monthNames, load)
    }

    /// Today's month first, reloaded on each visit so it follows the date.
    private func load() {
        guard let today = BikramSambatDate.today() else { return }
        months = WatchMonth.months(around: today, settings: WatchSettings.display(digits: digits, monthNames: monthNames))
        shown = today.year * 12 + today.month
    }
}
