// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import NepalKitWatchSupport
import SwiftUI

/// Kathmandu and each family clock, and the best time to call them all.
struct FamilyPage: View {
    @State private var people: [WatchPerson] = []

    @AppStorage(WatchSettings.digitsKey, store: WatchSettings.store) private var digits = ""
    @AppStorage(WatchSettings.monthNamesKey, store: WatchSettings.store) private var monthNames = ""

    private var settings: DisplaySettings { WatchSettings.display(digits: digits, monthNames: monthNames) }

    var body: some View {
        TimelineView(.everyMinute) { context in
            List {
                ForEach(WatchFamilyRow.rows(for: people, now: context.date, settings: settings)) { row in
                    FamilyRowView(row: row)
                }
                if let window = WatchFamilyRow.callWindow(for: people, now: context.date, settings: settings) {
                    Text(window)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .listRowBackground(Color.clear)
                } else {
                    Text(WatchDayCopy.noFamily)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .listRowBackground(Color.clear)
                }
                // The last row of the last page, as Settings sits at the end of a list.
                NavigationLink {
                    WatchSettingsView()
                } label: {
                    Label(WatchDayCopy.settingsTitle, systemImage: "gearshape")
                }
            }
        }
        .navigationTitle(WatchDayCopy.familyTitle)
        .onAppear { people = WatchPerson.stored() }
    }
}

private struct FamilyRowView: View {
    let row: WatchFamilyRow

    var body: some View {
        HStack {
            Circle()
                .fill(row.isAwake ? AnyShapeStyle(.green) : AnyShapeStyle(.secondary))
                .frame(width: 6, height: 6)
                .accessibilityHidden(true)
            VStack(alignment: .leading) {
                Text(row.city)
                if let note = row.dayNote {
                    Text(note)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            Text(row.time)
                .monospacedDigit()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(row.spoken)
    }
}

#Preview("Family") { FamilyPage() }
