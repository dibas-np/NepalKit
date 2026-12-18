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
        SettingsCard(title: Strings.displaySection) {
            SettingsRow(title: Strings.digitScriptLabel, detail: Strings.digitsDetail, symbol: Symbols.digits) {
                Picker(Strings.digitScriptLabel, selection: $settings.digits) {
                    Text(Strings.digitsLatin)
                        .tag(DigitScript.latin)
                        .accessibilityLabel(Strings.digitsLatinSpoken)
                    Text(Strings.digitsDevanagari)
                        .tag(DigitScript.devanagari)
                        .accessibilityLabel(Strings.digitsDevanagariSpoken)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
            }
            SettingsDivider()
            SettingsRow(title: Strings.monthNameLabel, detail: Strings.monthNamesDetail, symbol: Symbols.monthNames) {
                Picker(Strings.monthNameLabel, selection: $settings.monthNames) {
                    Text(Strings.monthsNepali).tag(MonthNameStyle.nepali)
                    Text(Strings.monthsTransliterated).tag(MonthNameStyle.transliterated)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
            }
            SettingsDivider()
            TimelineView(MidnightSchedule(timeZone: settings.timeZone)) { _ in
                SettingsRow(title: Strings.displayPreviewLabel, detail: Strings.previewDetail, symbol: Symbols.preview) {
                    Text(DisplayPreview.todayText(now: .now, timeZone: settings.timeZone, in: dataset, settings: settings.settings) ?? "")
                        .foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
            }
        }

        SettingsCard(title: Strings.timeZoneSection, footnote: Strings.timeZoneFootnote) {
            SettingsRow(title: Strings.timeZoneLabel, detail: Strings.timeZoneDetail, symbol: Symbols.timeZone) {
                Picker(Strings.timeZoneLabel, selection: $settings.timeReferenceSelection) {
                    Text(Strings.timeZoneNepal).tag(TimeReference.nepal)
                    Text(Strings.timeZoneLocal(zoneName: TimeReference.localZoneName(timeZone, locale: locale)))
                        .tag(TimeReference.local)
                }
                .labelsHidden()
                .fixedSize()
            }
        }

        SettingsCard(title: Strings.startupSection) {
            SettingsRow(title: Strings.launchAtLoginLabel, detail: Strings.launchAtLoginDetail, symbol: Symbols.launchAtLogin) {
                SettingsSwitch(title: Strings.launchAtLoginLabel, isOn: $loginItem.launchAtLogin)
            }
            if loginItem.requiresApproval {
                HStack {
                    Text(Strings.loginItemNeedsApproval).font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Button(Strings.openLoginItemsSettings) { loginItem.openLoginItemsSettings() }
                }
                .padding(.leading, 40)
            }
            if let failure = loginItem.setupError {
                Text(Strings.loginItemFailureReason(failure))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.leading, 40)
            }
        }

        SettingsCard(title: Strings.siriShortcutsSection, footnote: Strings.siriShortcutsSummary) {
            ForEach(Strings.siriShortcutCapabilities.enumerated(), id: \.element.id) { index, capability in
                if index > 0 { SettingsDivider() }
                // `SiriTipView` does not exist on macOS, so phrases are shown as text and
                // read together with the capability they invoke.
                SettingsRow(title: capability.title, detail: capability.phrase, symbol: Symbols.siri) { EmptyView() }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(capability.spokenDescription)
            }
        }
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
