// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import SwiftUI

struct AboutSettingsView: View {
    let metadata: AppMetadata
    @Environment(\.openURL) private var openURL

    var body: some View {
        Form {
            Section {
                VStack(spacing: 6) {
                    if let icon = metadata.applicationIcon {
                        Image(nsImage: icon).resizable().frame(width: 96, height: 96).accessibilityHidden(true)
                    }
                    Text(metadata.name).font(.title.bold()).padding(.top, 14)
                    Text(Strings.versionLabel(metadata.versionDescription)).monospacedDigit().foregroundStyle(.secondary)
                    Text(Strings.aboutTagline).font(.caption).foregroundStyle(.secondary).padding(.top, 6)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 22)
                .padding(.bottom, 18)
            }

            Section {
                LabeledContent {
                    HStack {
                        Button(Strings.starLabel, systemImage: Symbols.star.rawValue) { openURL(AppMetadata.repositoryURL) }
                        Button(Strings.viewSourceLabel, systemImage: Symbols.repository.rawValue) { openURL(AppMetadata.repositoryURL) }
                            .accessibilityValue(AppMetadata.repositoryURL.absoluteString)
                    }
                } label: {
                    Text(Strings.sourceCodeLabel)
                    Text(Strings.sourceLinkDetail)
                }
                LabeledContent {
                    ShareLink(item: AppMetadata.websiteURL) {
                        Label(Strings.shareLabel, systemImage: Symbols.share.rawValue)
                    }
                } label: {
                    Text(Strings.shareAppLabel)
                    Text(Strings.shareAppDetail)
                }
            }
        }
    }
}

#if DEBUG
#Preview("About") {
    AboutSettingsView(metadata: .current()).formStyle(.grouped).frame(width: 560, height: 420)
}
#endif
