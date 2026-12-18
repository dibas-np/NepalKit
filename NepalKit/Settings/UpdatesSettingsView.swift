// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import SwiftUI

/// This version, its update checks, and the calendar data it carries.
struct UpdatesSettingsView: View {
    @Bindable var updates: UpdateCheckModel
    let metadata: AppMetadata
    let dataset: CalendarDataset

    var body: some View {
        Form {
            Section(Strings.softwareUpdateSection) {
                HStack(spacing: 16) {
                    if let icon = metadata.applicationIcon {
                        Image(nsImage: icon).resizable().frame(width: 32, height: 32).accessibilityHidden(true)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: "\(metadata.name) \(metadata.versionDescription)")
                        Text(updates.summary()).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button(Strings.checkNowLabel, action: updates.checkNow)
                        .accessibilityLabel(Strings.checkForUpdatesLabelSpoken)
                }
                Toggle(isOn: $updates.automaticChecksSetting) {
                    Text(Strings.checkAutomaticallyLabel)
                    Text(Strings.checkAutomaticallyDetail)
                }
            }

            Section {
                LabeledContent(Strings.datasetLabel) { Text(dataset.version).monospacedDigit() }
                LabeledContent(Strings.yearsCoveredLabel) { Text(Strings.supportedRange(dataset.supportedRange)).monospacedDigit() }
                    .accessibilityElement(children: .combine)
                    .accessibilityValue(Strings.supportedRangeSpoken(dataset.supportedRange))
            } header: {
                Text(Strings.calendarDataSection)
            } footer: {
                if let note = Strings.provisionalYearsNote(dataset.provisionalYears) {
                    Text(note).font(.footnote).foregroundStyle(.secondary)
                }
            }
        }
    }
}

#if DEBUG
#Preview("Updates") {
    UpdatesSettingsView(updates: UpdateCheckModel(service: PreviewUpdateService()), metadata: .current(), dataset: AppData.dataset)
        .formStyle(.grouped)
        .frame(width: 560)
}
#endif
