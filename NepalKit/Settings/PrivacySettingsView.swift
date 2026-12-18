// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import SwiftUI

/// What goes online, where data lives, and how to keep it all on this Mac.
struct PrivacySettingsView: View {
    let openUpdates: () -> Void
    @Environment(\.openURL) private var openURL

    var body: some View {
        Form {
            Section {
                HStack(spacing: 16) {
                    Image(systemName: Symbols.privacy.rawValue)
                        .font(.title3)
                        .foregroundStyle(.white)
                        .frame(width: 32, height: 32)
                        .background(.blue, in: .rect(cornerRadius: 8))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(Strings.worksOfflineTitle)
                        Text(Strings.worksOfflineDetail).font(.caption).foregroundStyle(.secondary)
                    }
                }
                LabeledContent(Strings.goesOnlineForLabel, value: Strings.goesOnlineForValue)
                LabeledContent(Strings.dataLivesLabel, value: Strings.dataLivesValue)
            } footer: {
                Text(Strings.privacyFootnote).font(.footnote).foregroundStyle(.secondary)
            }

            Section {
                LabeledContent {
                    Button(Strings.openUpdatesLabel, action: openUpdates)
                } label: {
                    Text(Strings.updateChecksLabel)
                    Text(Strings.updateChecksSteps)
                }
                LabeledContent {
                    if let url = URL(string: "x-apple.systempreferences:com.apple.systempreferences.AppleIDSettings?icloud") {
                        Button(Strings.iCloudSettingsLabel) { openURL(url) }
                    }
                } label: {
                    Text(Strings.iCloudForNepalKitLabel)
                    Text(Strings.iCloudSteps)
                }
            } header: {
                Text(Strings.keepOnMacSection)
            } footer: {
                Text(Strings.keepOnMacFootnote).font(.footnote).foregroundStyle(.secondary)
            }
        }
    }
}

#if DEBUG
#Preview("Privacy") {
    PrivacySettingsView(openUpdates: {}).formStyle(.grouped).frame(width: 560)
}
#endif
