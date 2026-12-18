// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import SwiftUI

/// What to ask Siri, each also an action in Shortcuts.
struct SiriSettingsView: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        Form {
            Section {
                ForEach(Strings.siriShortcutCapabilities) { capability in
                    // `SiriTipView` does not exist on macOS, so phrases are shown as text and
                    // read together with the capability they invoke.
                    HStack(spacing: 16) {
                        Image(systemName: Symbols.siri.rawValue)
                            .foregroundStyle(.indigo)
                            .frame(width: 26, height: 26)
                            .background(.indigo.opacity(0.18), in: .rect(cornerRadius: 7))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(capability.title)
                            Text(capability.phrase).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(capability.spokenDescription)
                }
            } header: {
                Text(Strings.askSiriSection)
            } footer: {
                HStack(spacing: 16) {
                    Text(Strings.shortcutsFootnote).font(.footnote).foregroundStyle(.secondary)
                    Spacer()
                    if let url = URL(string: "shortcuts://") {
                        Button(Strings.openShortcutsLabel) { openURL(url) }
                    }
                }
            }
        }
    }
}

#if DEBUG
#Preview("Siri") {
    SiriSettingsView().formStyle(.grouped).frame(width: 560)
}
#endif
