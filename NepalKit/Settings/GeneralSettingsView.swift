// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import SwiftUI

/// Numerals, month names, the time zone NepalKit follows, startup and Siri.
struct GeneralSettingsView: View {
    @Bindable var settings: DisplaySettingsModel
    @Bindable var loginItem: LoginItemModel
    let dataset: CalendarDataset
    @Environment(\.timeZone) private var timeZone
    @Environment(\.locale) private var locale

    var body: some View {
        Form {
            Section(Strings.numbersAndNamesSection) {
                // A radio group shows its label inline, so the title and its line
                // under it sit in a LabeledContent with the choices beside them.
                LabeledContent {
                    Picker(Strings.digitScriptLabel, selection: $settings.digits) {
                        Text(verbatim: "0–9").tag(DigitScript.latin).accessibilityLabel(Strings.digitsLatinSpoken)
                        Text(verbatim: "०–९").tag(DigitScript.devanagari).accessibilityLabel(Strings.digitsDevanagariSpoken)
                    }
                    .pickerStyle(.radioGroup)
                    .horizontalRadioGroupLayout()
                    .labelsHidden()
                } label: {
                    Text(Strings.digitScriptLabel)
                    Text(Strings.digitsDetail)
                }

                LabeledContent {
                    Picker(Strings.monthNameLabel, selection: $settings.monthNames) {
                        Text(BikramSambatDate.monthName(shownMonth, style: .nepali)).tag(MonthNameStyle.nepali)
                        Text(BikramSambatDate.monthName(shownMonth, style: .transliterated)).tag(MonthNameStyle.transliterated)
                    }
                    .pickerStyle(.radioGroup)
                    .horizontalRadioGroupLayout()
                    .labelsHidden()
                } label: {
                    Text(Strings.monthNameLabel)
                    Text(Strings.monthNamesDetail)
                }

                TimelineView(MidnightSchedule(timeZone: settings.timeZone)) { _ in
                    LabeledContent {
                        Text(DisplayPreview.todayText(now: .now, timeZone: settings.timeZone, in: dataset, settings: settings.settings) ?? "")
                    } label: {
                        Text(Strings.displayPreviewLabel)
                        Text(Strings.previewDetail)
                    }
                }
            }

            Section {
                Picker(selection: $settings.timeReferenceSelection) {
                    Text(Strings.timeZoneNepal).tag(TimeReference.nepal)
                    Text(Strings.timeZoneLocal(zoneName: TimeReference.localZoneName(timeZone, locale: locale)))
                        .tag(TimeReference.local)
                } label: {
                    Text(Strings.timeZoneLabel)
                    Text(Strings.timeZoneDetail)
                }
            } header: {
                Text(Strings.timeZoneSection)
            } footer: {
                Text(Strings.timeZoneFootnote).font(.footnote).foregroundStyle(.secondary)
            }

            Section(Strings.startupSection) {
                Toggle(isOn: $loginItem.launchAtLogin) {
                    Text(Strings.openAtLoginLabel)
                    Text(Strings.openAtLoginDetail)
                }
                if loginItem.requiresApproval {
                    LabeledContent(Strings.loginItemNeedsApproval) {
                        Button(Strings.openLoginItemsSettings) { loginItem.openLoginItemsSettings() }
                    }
                }
                if let failure = loginItem.setupError {
                    Text(Strings.loginItemFailureReason(failure)).font(.footnote).foregroundStyle(.secondary)
                }
            }
        }
    }

    /// This month, so the month-name choices show a name the person will see today.
    private var shownMonth: Int {
        BikramSambatDate.today(timeZone: settings.timeZone)?.month ?? 1
    }
}

#if DEBUG
#Preview("General tab") {
    GeneralSettingsView(
        settings: .preview,
        loginItem: LoginItemModel(service: PreviewLoginService()),
        dataset: AppData.dataset
    )
    .frame(width: 460)
}
#endif
