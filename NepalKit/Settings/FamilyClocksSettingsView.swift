// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import NepalKitStore
import SwiftData
import SwiftUI

/// The people family clocks keep time for, their waking hours on one day's
/// axis, and the best time today to call everyone.
struct FamilyClocksSettingsView: View {
    let family: FamilyClocksModel
    let reference: TimeZone
    @State private var isAdding = false
    @State private var selected: FamilyMember?

    /// A colour per person, as Calendar gives each calendar one; you are blue.
    static let palette: [Color] = [.green, .orange, .purple, .pink, .teal, .yellow, .mint, .cyan]

    static func color(at index: Int) -> Color { palette[index % palette.count] }

    var body: some View {
        Form {
            Section {
                TimelineView(.everyMinute) { context in
                    FamilyDay(family: family, reference: reference, now: context.date)
                }
            } header: {
                Text(Strings.todaySection)
            } footer: {
                Text(Strings.familyBarsFootnote).font(.footnote).foregroundStyle(.secondary)
            }

            Section {
                TimelineView(.everyMinute) { context in
                    ForEach(family.members.enumerated(), id: \.element.persistentModelID) { index, member in
                        PersonRow(
                            member: member, color: Self.color(at: index), now: context.date, reference: reference,
                            isSelected: selected == member, select: { selected = selected == member ? nil : member }
                        )
                        .contextMenu {
                            Button(Strings.moveUpLabel) { family.move(from: IndexSet(integer: index), to: index - 1) }
                                .disabled(index == 0)
                            Button(Strings.moveDownLabel) { family.move(from: IndexSet(integer: index), to: index + 2) }
                                .disabled(index == family.members.count - 1)
                            Button(Strings.deleteEventLabel, systemImage: Symbols.delete.rawValue, role: .destructive) { family.delete(member) }
                        }
                    }
                }
                HStack(spacing: 0) {
                    Button(Strings.addPersonLabel, systemImage: Symbols.add.rawValue) { isAdding = true }
                    Divider().frame(height: 14).padding(.horizontal, 4)
                    Button(Strings.removePersonLabel, systemImage: Symbols.remove.rawValue) {
                        if let selected { family.delete(selected) }
                        selected = nil
                    }
                    .disabled(selected == nil)
                    Spacer()
                }
                .labelStyle(.iconOnly)
                .buttonStyle(.borderless)
            } header: {
                Text(Strings.peopleSection)
            } footer: {
                Text(Strings.peopleFootnote).font(.footnote).foregroundStyle(.secondary)
            }
        }
        .sheet(isPresented: $isAdding) { AddPersonSheet(family: family) }
    }
}

/// A person's initial in their colour.
private struct Avatar: View {
    let initials: String
    let color: Color

    var body: some View {
        Text(initials)
            .font(.caption2.bold())
            .foregroundStyle(.white)
            .frame(width: 26, height: 26)
            .background(color, in: .circle)
            .accessibilityHidden(true)
    }
}

/// A person in the list: who, where, and their time against yours.
private struct PersonRow: View {
    let member: FamilyMember
    let color: Color
    let now: Date
    let reference: TimeZone
    let isSelected: Bool
    let select: () -> Void

    var body: some View {
        Button(action: select) {
            HStack(spacing: 10) {
                Avatar(initials: String(member.name.prefix(1)), color: color)
                VStack(alignment: .leading, spacing: 2) {
                    Text(member.name)
                    Text(member.city).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Text(verbatim: "\(FamilyClocksModel.clock(for: member.timeZone, now: now, reference: reference).time) · "
                    + FamilyClocksModel.offset(of: member.timeZone, from: reference, at: now))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .padding(.vertical, 2)
        .listRowBackground(isSelected ? Color.accentColor.opacity(0.25) : nil)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// One day on a line for everyone: when each is awake, the hours that suit all,
/// and now.
private struct FamilyDay: View {
    let family: FamilyClocksModel
    let reference: TimeZone
    let now: Date

    private static let nameWidth: CGFloat = 170
    private static let rowHeight: CGFloat = 44

    var body: some View {
        let today = GregorianDate.today(now: now, timeZone: reference)
        let window = family.bestWindow(now: now, reference: reference)
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                Color.clear.frame(width: Self.nameWidth, height: 1)
                HStack {
                    ForEach(Strings.dayAxis.indices, id: \.self) { index in
                        if index > 0 { Spacer() }
                        Text(Strings.dayAxis[index])
                    }
                }
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.secondary)
            }
            if let today {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 0) {
                        NameCell(initials: Strings.meInitials, name: Strings.youLabel, city: FamilyClocksModel.city(of: reference),
                                 zone: reference, now: now, color: .blue)
                        ForEach(family.members.enumerated(), id: \.element.persistentModelID) { index, member in
                            NameCell(initials: String(member.name.prefix(1)), name: member.name, city: member.city,
                                     zone: member.timeZone, now: now, color: FamilyClocksSettingsView.color(at: index))
                        }
                    }
                    .frame(width: Self.nameWidth, alignment: .leading)
                    VStack(spacing: 0) {
                        AwakeBar(spans: CallWindow.awakeSpans(of: reference, on: today, in: reference), color: .blue)
                        ForEach(family.members.enumerated(), id: \.element.persistentModelID) { index, member in
                            AwakeBar(spans: CallWindow.awakeSpans(of: member.timeZone, on: today, in: reference),
                                     color: FamilyClocksSettingsView.color(at: index))
                        }
                    }
                    .overlay {
                        DayMarks(
                            window: window.flatMap { window in
                                FamilyClocksModel.dayFraction(window.start, on: today, in: reference).flatMap { start in
                                    FamilyClocksModel.dayFraction(window.end, on: today, in: reference).map { start ... $0 }
                                }
                            },
                            now: FamilyClocksModel.dayFraction(now, on: today, in: reference)
                        )
                    }
                }
            }
            HStack(alignment: .firstTextBaseline) {
                if let window {
                    Text(Strings.bestTimeToCallShort(FamilyClocksModel.windowText(window, in: reference))).monospacedDigit()
                } else if !family.members.isEmpty {
                    Text(Strings.noTimeEveryoneIsAwake)
                }
                Spacer()
                Text(FamilyClocksModel.city(of: reference) == Strings.kathmandu ? Strings.nepalTimeCaption : FamilyClocksModel.city(of: reference))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 8)
        }
        .padding(.vertical, 6)
    }
}

private struct NameCell: View {
    let initials: String
    let name: String
    let city: String
    let zone: TimeZone
    let now: Date
    let color: Color

    var body: some View {
        HStack(spacing: 8) {
            Avatar(initials: initials, color: color)
            VStack(alignment: .leading, spacing: 0) {
                Text(name)
                Text(Strings.cityAndTime(city, now.formatted(Date.FormatStyle(date: .omitted, time: .shortened, timeZone: zone))))
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .frame(height: 44)
        .accessibilityElement(children: .combine)
    }
}

/// One person's waking stretches across the day.
private struct AwakeBar: View {
    let spans: [ClosedRange<Double>]
    let color: Color

    var body: some View {
        Canvas { context, size in
            let track = CGRect(x: 0, y: (size.height - 8) / 2, width: size.width, height: 8)
            context.fill(Path(roundedRect: track, cornerRadius: 4), with: .color(.secondary.opacity(0.2)))
            for span in spans {
                let rect = CGRect(x: span.lowerBound * size.width, y: track.minY,
                                  width: (span.upperBound - span.lowerBound) * size.width, height: 8)
                context.fill(Path(roundedRect: rect, cornerRadius: 4), with: .color(color))
            }
        }
        .frame(height: 44)
        .accessibilityHidden(true)
    }
}

/// The hours that suit everyone, outlined, and a red line at now.
private struct DayMarks: View {
    let window: ClosedRange<Double>?
    let now: Double?

    var body: some View {
        Canvas { context, size in
            if let window {
                let rect = CGRect(x: window.lowerBound * size.width, y: 0, width: (window.upperBound - window.lowerBound) * size.width,
                                  height: size.height)
                let shape = Path(roundedRect: rect, cornerRadius: 6)
                context.fill(shape, with: .color(.primary.opacity(0.06)))
                context.stroke(shape, with: .color(.primary.opacity(0.14)), lineWidth: 1)
            }
            if let now {
                let line = CGRect(x: now * size.width - 0.75, y: -4, width: 1.5, height: size.height + 8)
                context.fill(Path(line), with: .color(.red))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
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
