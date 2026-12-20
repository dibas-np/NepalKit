// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation

/// An identifier Info.plist carries from `Config/Signing.xcconfig`, so a build
/// signed by another team finds its own App Group and iCloud container. A bundle
/// without it, such as a test runner, gets the release's.
enum BuildIdentifier {
    static func value(_ key: String, in bundle: Bundle = .main, otherwise release: String) -> String {
        resolve(bundle.object(forInfoDictionaryKey: key), otherwise: release)
    }

    static func resolve(_ value: Any?, otherwise release: String) -> String {
        guard let text = value as? String, !text.isEmpty, !text.contains("$(") else { return release }
        return text
    }
}
