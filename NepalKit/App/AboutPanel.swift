// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppKit

/// The standard About panel, with where NepalKit's dates come from.
enum AboutPanel {
    static var credits: NSAttributedString {
        let text = NSMutableAttributedString(string: Strings.aboutCredits + "\n\n", attributes: [
            .font: NSFont.systemFont(ofSize: NSFont.smallSystemFontSize),
            .foregroundColor: NSColor.secondaryLabelColor,
        ])
        text.append(NSAttributedString(string: Strings.sourceLinkTitle, attributes: [
            .font: NSFont.systemFont(ofSize: NSFont.smallSystemFontSize),
            .link: AppMetadata.repositoryURL,
        ]))
        return text
    }

    static func show() {
        WindowPresentation.present(open: { NSApp.orderFrontStandardAboutPanel(options: [.credits: credits]) })
    }
}
