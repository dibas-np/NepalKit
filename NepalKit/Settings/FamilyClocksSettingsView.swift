// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import NepalKitStore
import SwiftData
import SwiftUI

/// The people family clocks keep time for, their waking hours on a strip,
/// and the best time today to call everyone.
struct FamilyClocksSettingsView: View {
    let family: FamilyClocksModel
    let reference: TimeZone
    @State private var isAdding = false

    private static let rowHeight: CGFloat = 40

    var body: some View {
        SettingsCard(title: Strings.familyClocksSection, footnote: Strings.familyStripFootnote) {
            TimelineView(.everyMinute) { context in
                FamilyStrip(family: family, reference: reference, now: context.date)
            }
            .padding(.vertical, 6)
        }

        SettingsCard {
            if !family.members.isEmpty {
                // A list inside the card, so people still reorder by dragging.
                List {
                    ForEach(family.members, id: \.persistentModelID) { member in
                        SettingsRow(title: member.name, detail: member.city, symbol: Symbols.family) {
                            Button(Strings.deleteEventLabel, systemImage: Symbols.delete.rawValue) { family.delete(member) }
                                .labelStyle(.iconOnly)
                                .buttonStyle(.borderless)
                        }
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                    }
                    .onMove(perform: family.move)
                    .onDelete { offsets in offsets.map { family.members[$0] }.forEach(family.delete) }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .scrollDisabled(true)
                .frame(height: CGFloat(family.members.count) * Self.rowHeight)
                SettingsDivider()
            }
            HStack {
                Spacer()
                Button(Strings.addPersonLabel, systemImage: Symbols.add.rawValue) { isAdding = true }
                    .buttonStyle(.glass)
            }
            .padding(.top, family.members.isEmpty ? 0 : 6)
        }
        .sheet(isPresented: $isAdding) { AddPersonSheet(family: family) }
    }
}

private struct FamilyStrip: View {
    let family: FamilyClocksModel
    let reference: TimeZone
    let now: Date

    var body: some View {
        let today = GregorianDate.today(now: now, timeZone: reference)
        let window = family.bestWindow(now: now, reference: reference)
        VStack(alignment: .leading, spacing: 8) {
            if let today {
                FamilyStripRow(name: Strings.youLabel, city: FamilyClocksModel.city(of: reference),
                               spans: CallWindow.awakeSpans(of: reference, on: today, in: reference), tint: .red)
                ForEach(family.members, id: \.persistentModelID) { member in
                    FamilyStripRow(name: member.name, city: member.city,
                                   spans: CallWindow.awakeSpans(of: member.timeZone, on: today, in: reference), tint: .gray)
                }
            }
            if let window {
                Text(Strings.bestTimeToCall(FamilyClocksModel.windowText(window, in: reference)))
                    .font(.callout)
                    .bold()
            } else if !family.members.isEmpty {
                Text(Strings.noTimeEveryoneIsAwake).font(.callout)
            }
        }
    }
}

private struct FamilyStripRow: View {
    let name: String
    let city: String
    let spans: [ClosedRange<Double>]
    let tint: Color

    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text(name)
                Text(city).font(.caption).foregroundStyle(.secondary)
            }
            .frame(width: 110, alignment: .leading)
            Capsule()
                .fill(.quaternary)
                .frame(height: 14)
                .overlay(alignment: .leading) {
                    // Each waking stretch, placed along the 24 hours.
                    Canvas { context, size in
                        for span in spans {
                            let rect = CGRect(x: span.lowerBound * size.width, y: 0,
                                              width: (span.upperBound - span.lowerBound) * size.width, height: size.height)
                            context.fill(Path(roundedRect: rect, cornerRadius: size.height / 2), with: .style(tint))
                        }
                    }
                }
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
    }
}

private struct AddPersonSheet: View {
    let family: FamilyClocksModel
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var search = ""
    @State private var zone: TimeZone?

    var body: some View {
        Form {
            TextField(Strings.personNameLabel, text: $name)
            TextField(Strings.searchCityPrompt, text: $search)
            List(selection: Binding(get: { zone?.identifier }, set: { zone = $0.flatMap(TimeZone.init(identifier:)) })) {
                ForEach(TimeZoneSearch.matches(search), id: \.self) { identifier in
                    Text(TimeZoneSearch.label(for: identifier)).tag(identifier)
                }
            }
            .frame(minHeight: 200)
        }
        .formStyle(.grouped)
        .frame(minWidth: 420, minHeight: 420)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button(Strings.cancelLabel) { dismiss() } }
            ToolbarItem(placement: .confirmationAction) {
                Button(Strings.addPersonLabel) {
                    if let zone { family.add(name: name, city: FamilyClocksModel.city(of: zone), timeZone: zone) }
                    dismiss()
                }
                .disabled(zone == nil)
            }
        }
    }
}

#if DEBUG
#Preview("Family Clocks") {
    let family = FamilyClocksModel(container: try! LocalStore.container(inMemory: true)) // swiftlint:disable:this force_try
    for (name, zone) in [("Dai", "Australia/Sydney"), ("Bhai", "Asia/Qatar"), ("Didi", "Europe/London")] {
        if let zone = TimeZone(identifier: zone) { family.add(name: name, city: FamilyClocksModel.city(of: zone), timeZone: zone) }
    }
    return FamilyClocksSettingsView(family: family, reference: .nepal)
        .frame(width: 560, height: 520)
}
#endif
