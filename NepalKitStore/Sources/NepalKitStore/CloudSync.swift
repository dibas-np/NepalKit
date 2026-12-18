// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import SwiftData

/// NepalKit's iCloud: the container that carries the store, and the switch for
/// it and for settings sync. Info.plist sets `NepalKitSyncs` to
/// `$(CODE_SIGNING_ALLOWED)`, so a build signed with the iCloud entitlements
/// syncs and an unsigned one (tests, CI) keeps everything on the device.
public enum CloudSync {
    public static let containerIdentifier = BuildIdentifier.value("NepalKitICloudContainer", otherwise: "iCloud.com.dibas.NepalKit")
    public static let enabledInfoKey = "NepalKitSyncs"

    public static func isEnabled(in bundle: Bundle = .main) -> Bool {
        isEnabled(bundle.object(forInfoDictionaryKey: enabledInfoKey))
    }

    static func isEnabled(_ value: Any?) -> Bool {
        switch value {
        case let flag as Bool: flag
        case let text as String: text == "YES"
        default: false
        }
    }

    static func database(syncs: Bool) -> ModelConfiguration.CloudKitDatabase {
        syncs ? .private(containerIdentifier) : .none
    }
}
