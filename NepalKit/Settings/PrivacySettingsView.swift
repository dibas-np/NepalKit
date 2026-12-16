// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import SwiftUI

struct PrivacySettingsView: View {
    var body: some View {
        Form {
            Section {
                Text(Strings.privacySummary)
                LabeledContent(Strings.privacyNetworkLabel, value: Strings.privacyNetworkValue)
                LabeledContent(Strings.privacyDataLabel, value: Strings.privacyDataValue)
            } footer: {
                Text(Strings.privacyNetworkFootnote)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}

#if DEBUG
#Preview("Privacy tab") {
    PrivacySettingsView()
        .frame(width: 460)
}
#endif
