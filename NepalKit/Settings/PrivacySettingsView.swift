// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import SwiftUI

struct PrivacySettingsView: View {
    var body: some View {
        SettingsCard(footnote: Strings.privacyNetworkFootnote) {
            Text(Strings.privacySummary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.bottom, 6)
            SettingsRow(title: Strings.privacyNetworkLabel, symbol: Symbols.network) {
                Text(Strings.privacyNetworkValue).foregroundStyle(.secondary)
            }
            SettingsDivider()
            SettingsRow(title: Strings.privacyDataLabel, symbol: Symbols.storage) {
                Text(Strings.privacyDataValue).foregroundStyle(.secondary)
            }
        }
    }
}

#if DEBUG
#Preview("Privacy tab") {
    PrivacySettingsView()
        .frame(width: 460)
}
#endif
