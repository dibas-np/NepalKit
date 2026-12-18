// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import SwiftUI

/// A settings page: its title large, then its cards, scrolling as one.
struct SettingsPage<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(title)
                    .font(.title2.bold())
                    .accessibilityAddTraits(.isHeader)
                content
            }
            .padding(20)
            // Cards stop growing at a readable width; a wider window leaves the rest empty.
            .frame(maxWidth: 680, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// A rounded card of rows, its heading inside it and a note under them.
struct SettingsCard<Content: View>: View {
    var title: String?
    var footnote: String?
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let title {
                Text(title)
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.bottom, 6)
            }
            content
            if let footnote {
                Text(footnote)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 8)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(nsColor: .quaternarySystemFill), in: .rect(cornerRadius: 16))
    }
}

/// A setting: its icon, title and what it does, with its control at the end.
struct SettingsRow<Control: View>: View {
    let title: String
    var detail: String?
    var symbol: Symbols?
    /// A row that belongs to the one above it, set in under its title.
    var isNested = false
    @ViewBuilder let control: Control

    var body: some View {
        HStack(spacing: 12) {
            if let symbol {
                Image(systemName: symbol.rawValue)
                    .symbolRenderingMode(.monochrome)
                    .foregroundStyle(.tint)
                    .frame(width: 28, height: 28)
                    .background(Color(nsColor: .quaternarySystemFill), in: .rect(cornerRadius: 7))
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                if let detail {
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 12)
            control
        }
        .padding(.vertical, 7)
        .padding(.leading, isNested ? 40 : 0)
    }
}

/// A switch for a settings row: the row shows the title, VoiceOver still reads it.
struct SettingsSwitch: View {
    let title: String
    @Binding var isOn: Bool

    var body: some View {
        Toggle(title, isOn: $isOn)
            .labelsHidden()
            .toggleStyle(.switch)
    }
}

/// The line between rows, starting under the titles.
struct SettingsDivider: View {
    var body: some View {
        Divider().padding(.leading, 40)
    }
}
