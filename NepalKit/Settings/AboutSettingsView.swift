// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import SwiftUI

/// NepalKit's icon, name and version, and where its source lives.
struct AboutSettingsView: View {
    let metadata: AppMetadata

    var body: some View {
        SettingsCard {
            VStack(spacing: 8) {
                if let icon = metadata.applicationIcon {
                    Image(nsImage: icon)
                        .resizable()
                        .frame(width: 96, height: 96)
                        .accessibilityHidden(true)
                }
                Text(metadata.name)
                    .font(.title.bold())
                Text(Strings.versionLabel(metadata.versionDescription))
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
        }

        SettingsCard {
            SettingsRow(title: Strings.sourceLinkTitle, detail: Strings.sourceLinkDetail, symbol: Symbols.repository) {
                Link(Strings.sourceLinkTitle, destination: AppMetadata.repositoryURL)
                    .buttonStyle(.glass)
                    .accessibilityLabel(Strings.repositoryLabel)
                    .accessibilityValue(AppMetadata.repositoryURL.absoluteString)
            }
        }
    }
}

#if DEBUG
#Preview("About") {
    SettingsPage(title: Strings.aboutTabTitle) { AboutSettingsView(metadata: .current()) }
        .frame(width: 560, height: 420)
}
#endif
