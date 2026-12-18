// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import SwiftUI

struct UpdatesSettingsView: View {
    @Bindable var updates: UpdateCheckModel
    let metadata: AppMetadata
    let dataset: CalendarDataset

    var body: some View {
        SettingsCard(title: Strings.updatesSection, footnote: updates.statusText) {
            SettingsRow(title: Strings.versionLabel(metadata.versionDescription), detail: lastChecked, symbol: Symbols.update) {
                Button(Strings.checkForUpdatesLabel, action: updates.checkNow)
                    .accessibilityLabel(Strings.checkForUpdatesLabelSpoken)
            }
            SettingsDivider()
            SettingsRow(title: Strings.updateAutomaticallyLabel, detail: Strings.automaticUpdatesDetail, symbol: Symbols.automaticUpdates) {
                SettingsSwitch(title: Strings.updateAutomaticallyLabel, isOn: $updates.automaticChecksSetting)
            }
        }

        SettingsCard(title: Strings.datasetVersionLabel, footnote: Strings.provisionalYearsNote(dataset.provisionalYears)) {
            SettingsRow(title: Strings.datasetVersionLabel, symbol: Symbols.dataset) {
                Text(dataset.version).monospacedDigit().foregroundStyle(.secondary)
            }
            SettingsDivider()
            SettingsRow(title: Strings.supportedRangeLabel, symbol: Symbols.supportedRange) {
                Text(Strings.supportedRange(dataset.supportedRange)).monospacedDigit().foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(Strings.supportedRangeLabel)
            .accessibilityValue(Strings.supportedRangeSpoken(dataset.supportedRange))
        }
    }

    private var lastChecked: String? {
        updates.lastCheckDate.map { Strings.updateLastChecked($0.formatted(date: .abbreviated, time: .shortened)) }
    }
}

#if DEBUG
#Preview("Updates tab") {
    UpdatesSettingsView(
        updates: UpdateCheckModel(service: PreviewUpdateService()),
        metadata: .current(),
        dataset: AppData.dataset
    )
    .frame(width: 460)
}
#endif
