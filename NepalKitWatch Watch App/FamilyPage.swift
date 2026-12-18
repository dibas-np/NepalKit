// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import NepalKitWatchSupport
import SwiftUI

struct FamilyPage: View {
    private let synced = WatchSyncedData.shared

    @AppStorage(WatchSettings.digitsKey, store: WatchSettings.store) private var digits = ""
    @AppStorage(WatchSettings.monthNamesKey, store: WatchSettings.store) private var monthNames = ""

    private var settings: DisplaySettings { WatchSettings.display(digits: digits, monthNames: monthNames) }

    var body: some View {
        TimelineView(.everyMinute) { context in
            List {
                ForEach(WatchFamilyRow.rows(for: synced.people, now: context.date, settings: settings)) { row in
                    FamilyRowView(row: row)
                }
                if let window = WatchFamilyRow.callWindow(for: synced.people, now: context.date, settings: settings) {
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
                NavigationLink {
                    WatchSettingsView()
                } label: {
                    Label(WatchDayCopy.settingsTitle, systemImage: "gearshape")
                }
            }
        }
        .navigationTitle(WatchDayCopy.familyTitle)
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
