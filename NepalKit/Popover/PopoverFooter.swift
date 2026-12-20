// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import SwiftUI

struct PopoverFooter: View {
    let openSettings: () -> Void
    let updates: UpdateCheckModel

    var body: some View {
        GlassEffectContainer(spacing: 8) {
            VStack(spacing: 8) {
                if updates.isUpdateAvailable {
                    UpdateButton(checkNow: updates.checkNow)
                }
                HStack(spacing: 8) {
                    SettingsButton(openSettings: openSettings)
                    QuitButton()
                }
            }
            .controlSize(.large)
            .padding(12)
        }
    }
}

private struct UpdateButton: View {
    let checkNow: () -> Void

    var body: some View {
        Button(action: checkNow) {
            Label(Strings.updateButtonLabel, systemImage: Symbols.update.rawValue).frame(maxWidth: .infinity)
        }
        .buttonStyle(.glassProminent)
        .symbolRenderingMode(.monochrome)
        .accessibilityLabel(Strings.updateButtonLabelSpoken)
        .accessibilityHint(Strings.updateButtonHelp)
    }
}

private struct SettingsButton: View {
    let openSettings: () -> Void

    var body: some View {
        Button {
            WindowPresentation.present(open: openSettings)
        } label: {
            Label(Strings.settingsLabel, systemImage: Symbols.settings.rawValue).frame(maxWidth: .infinity)
        }
        .buttonStyle(.glass)
        .symbolRenderingMode(.monochrome)
        .accessibilityLabel(Strings.settingsLabelSpoken)
        .accessibilityHint(Strings.settingsHelp)
    }
}

private struct QuitButton: View {
    var body: some View {
        Button(action: AppTermination.quit) {
            Label(Strings.quitFooterLabel, systemImage: Symbols.quit.rawValue).frame(maxWidth: .infinity)
        }
        .buttonStyle(.glass)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Strings.quitLabel)
        .accessibilityHint(Strings.quitHelp)
    }
}
