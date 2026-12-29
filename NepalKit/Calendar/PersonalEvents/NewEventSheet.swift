// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import NepalKitStore
import SwiftUI

struct NewEventSheet: View {
    @State var draft: EventDraft
    let today: BikramSambatDate
    let settings: DisplaySettings
    var isEditing = false
    let add: (EventDraft) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var quickText = ""
    @FocusState private var titleIsFocused: Bool

    var body: some View {
        Form {
            if !isEditing {
                Section(Strings.quickAddSection) {
                    TextField(Strings.quickAddSection, text: $quickText, prompt: Text(Strings.quickAddPrompt))
                        .labelsHidden()
                        .onSubmit {
                            if let parsed = QuickAdd.parse(quickText, today: today) {
                                draft.take(parsed)
                            }
                        }
                    if let parsed = QuickAdd.parse(quickText, today: today) {
                        Text(Strings.understoodAs(parsed.trimmedTitle, parsed.date.formatted(settings)))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            Section {
                FormTextField(label: Strings.eventTitleLabel, text: $draft.title)
                    .focused($titleIsFocused)
                BikramSambatDatePicker(title: Strings.eventDateLabel, date: $draft.date, settings: settings)
                if let gregorian = GregorianDate(draft.date, in: AppData.dataset) {
                    LabeledContent(Strings.gregorianLabel, value: gregorian.formatted(digits: settings.digits))
                }
            }
            EventTimeSection(draft: $draft)
            Section {
                FormTextField(label: Strings.eventLocationLabel, text: $draft.location)
                FormTextField(label: Strings.notesLabel, text: $draft.notes, axis: .vertical)
                    .lineLimit(2 ... 8)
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
                if draft.isAllDay {
                    Picker(Strings.alertLabel, selection: $draft.alert) {
                        ForEach(EventAlert.allCases) { Text($0.title).tag($0) }
                    }
                } else {
                    Picker(Strings.alertLabel, selection: $draft.alertMinutesBefore) {
                        ForEach([nil, 0, 10, 30, 60, 24 * 60], id: \.self) { Text(Strings.timedAlert($0)).tag($0) }
                    }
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
                VStack(alignment: .leading) {
                    if draft.datesStopAtRangeEnd(from: today) {
                        Text(Strings.nextDatesRangeEnd(AppData.dataset.supportedRange.upperBound, digits: settings.digits))
                    }
                    Text(Strings.lunarDatesFootnote)
                }
                .font(.footnote)
                .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .onAppear { titleIsFocused = true }
        .frame(minWidth: 460, minHeight: 560)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(Strings.cancelLabel) { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(isEditing ? Strings.saveLabel : Strings.addEventLabel) {
                    add(draft)
                    dismiss()
                }
                .disabled(!draft.isValid())
            }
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
