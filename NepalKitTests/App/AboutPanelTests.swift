// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppKit
import Testing
@testable import NepalKit

@MainActor
struct AboutPanelTests {
    @Test func theCreditsNameTheSourcesAndLinkTheCode() {
        let credits = AboutPanel.credits
        #expect(credits.string.contains("Panchanga"))
        #expect(credits.string.contains("GNU GPL"))
        var linked: URL?
        credits.enumerateAttribute(.link, in: NSRange(location: 0, length: credits.length)) { value, _, _ in
            if let url = value as? URL { linked = url }
        }
        #expect(linked == AppMetadata.repositoryURL)
    }
}
