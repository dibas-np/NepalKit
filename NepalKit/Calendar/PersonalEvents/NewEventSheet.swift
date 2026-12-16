// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import NepalKitStore
import SwiftUI

/// A new personal event: its Bikram Sambat date, how it repeats (by date or by
/// tithi), its alert, and its next three dates.
struct NewEventSheet: View {
    @State var draft: EventDraft
    let today: BikramSambatDate
    let settings: DisplaySettings
    let add: (EventDraft) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var quickText = ""

    var body: some View {
        Form {
            Section(Strings.quickAddSection) {
                TextField(Strings.quickAddPrompt, text: $quickText)
                    .onSubmit {
                        if let parsed = QuickAdd.parse(quickText, today: today) {
                            draft = parsed
                        }
                    }
                if let parsed = QuickAdd.parse(quickText, today: today) {
                    Text(Strings.understoodAs(parsed.trimmedTitle, parsed.date.formatted(settings)))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Section {
                TextField(Strings.eventTitleLabel, text: $draft.title)
                BikramSambatDatePicker(date: $draft.date, settings: settings)
                if let gregorian = GregorianDate(draft.date, in: AppData.dataset) {
                    LabeledContent(Strings.gregorianLabel, value: gregorian.formatted(digits: settings.digits))
                }
            }
            Section(Strings.repeatLabel) {
                Picker(Strings.repeatLabel, selection: $draft.repeats) {
                    ForEach(EventRepeat.allCases, id: \.self) { rule in
                        Text(Strings.repeatTitle(rule, date: draft.date, settings: settings)).tag(rule)
                    }
                }
                .pickerStyle(.inline)
                .labelsHidden()
                if draft.repeats.followsTheMoon {
                    TithiPicker(draft: $draft, settings: settings)
                }
            }
            Section {
                Picker(Strings.alertLabel, selection: $draft.alert) {
                    ForEach(EventAlert.allCases) { Text($0.title).tag($0) }
                }
                Toggle(Strings.addToAppleCalendarLabel, isOn: $draft.addsToAppleCalendar)
                Toggle(Strings.showOnWatchLabel, isOn: $draft.showsOnWatch)
            }
            Section {
                ForEach(draft.nextDates(from: today), id: \.self) { date in
                    LabeledContent(date.formatted(settings),
                                   value: GregorianDate(date, in: AppData.dataset)?.formatted(digits: settings.digits) ?? "")
                }
            } header: {
                Text(Strings.nextThreeDates)
            } footer: {
                Text(Strings.lunarDatesFootnote)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(minWidth: 460, minHeight: 560)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(Strings.cancelLabel) { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(Strings.addEventLabel) {
                    add(draft)
                    dismiss()
                }
                .disabled(!draft.isValid())
            }
        }
    }
}

private struct BikramSambatDatePicker: View {
    @Binding var date: BikramSambatDate
    let settings: DisplaySettings

    var body: some View {
        let lengths = AppData.dataset.monthLengths(for: date.year) ?? Array(repeating: 30, count: 12)
        LabeledContent(Strings.eventDateLabel) {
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

private struct TithiPicker: View {
    @Binding var draft: EventDraft
    let settings: DisplaySettings

    var body: some View {
        LabeledContent(Strings.tithiLabel) {
            HStack {
                Picker(Strings.monthLabel, selection: $draft.lunarMonth) {
                    ForEach(1 ... 12, id: \.self) { Text(LunarMonth(month: $0).name(style: settings.monthNames)).tag($0) }
                }
                Picker(Strings.pakshaLabel, selection: $draft.paksha) {
                    Text(Paksha.shukla.name(style: settings.monthNames)).tag(Paksha.shukla)
                    Text(Paksha.krishna.name(style: settings.monthNames)).tag(Paksha.krishna)
                }
                Picker(Strings.tithiLabel, selection: $draft.tithiDay) {
                    ForEach(1 ... 15, id: \.self) { day in
                        Text(Tithi(paksha: draft.paksha, day: day)?.name(style: settings.monthNames) ?? "").tag(day)
                    }
                }
            }
            .labelsHidden()
            .fixedSize()
        }
    }
}

#if DEBUG
#Preview("New event") {
    NewEventSheet(
        draft: EventDraft(date: BikramSambatDate(year: 2083, month: 9, day: 6), title: "Hajurba's birthday", repeats: .yearlyOnTithi),
        today: BikramSambatDate(year: 2083, month: 9, day: 1),
        settings: DisplaySettings(digits: .devanagari, monthNames: .nepali),
        add: { _ in }
    )
}
#endif
