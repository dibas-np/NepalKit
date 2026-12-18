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
                    updateButton
                }
                // Settings and Quit fill the bottom, as in the menu bar's own panels.
                HStack(spacing: 8) {
                    settingsButton
                    quitButton
                }
            }
            .controlSize(.large)
            .padding(12)
        }
    }

    private var updateButton: some View {
        Button(action: updates.checkNow) {
            Label(Strings.updateButtonLabel, systemImage: Symbols.update.rawValue).frame(maxWidth: .infinity)
        }
        .buttonStyle(.glassProminent)
        .symbolRenderingMode(.monochrome)
        .accessibilityLabel(Strings.updateButtonLabelSpoken)
        .accessibilityHint(Strings.updateButtonHelp)
    }

    private var settingsButton: some View {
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

    private var quitButton: some View {
        Button(action: AppTermination.quit) {
            Label(Strings.quitFooterLabel, systemImage: Symbols.quit.rawValue).frame(maxWidth: .infinity)
        }
        .buttonStyle(.glass)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Strings.quitLabel)
        .accessibilityHint(Strings.quitHelp)
    }
}
