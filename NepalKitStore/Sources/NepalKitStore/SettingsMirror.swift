// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation

/// Where synced settings live: iCloud key-value storage, or a fake in tests.
public protocol SettingsCloud: AnyObject {
    func object(forKey key: String) -> Any?
    func set(_ value: Any?, forKey key: String)
    @discardableResult func synchronize() -> Bool
}

extension NSUbiquitousKeyValueStore: SettingsCloud {}

/// Copies the settings a person expects on every device between this device's
/// defaults and iCloud. Settings about one machine, such as the menu bar's
/// format or hidden calendars, stay local.
///
/// Off until the app is signed with the iCloud key-value entitlement and its
/// Info.plist sets `NepalKitSyncsSettings`.
public struct SettingsMirror {
    public static let keys = [
        SharedSettings.digitScriptKey, SharedSettings.monthNameStyleKey, SharedSettings.followedFestivalsKey,
        SharedSettings.remindsHolidaysKey, SharedSettings.remindsFestivalsKey, SharedSettings.remindsBirthdaysKey,
    ]
    public static let enabledInfoKey = "NepalKitSyncsSettings"

    private let local: UserDefaults
    private let cloud: SettingsCloud

    public init(local: UserDefaults, cloud: SettingsCloud) {
        self.local = local
        self.cloud = cloud
    }

    public static func isEnabled(in bundle: Bundle = .main) -> Bool {
        bundle.object(forInfoDictionaryKey: enabledInfoKey) as? Bool == true
    }

    /// Sends this device's values that iCloud doesn't have yet.
    public func push() {
        var changed = false
        for key in Self.keys where !Self.same(local.object(forKey: key), cloud.object(forKey: key)) {
            cloud.set(local.object(forKey: key), forKey: key)
            changed = true
        }
        if changed { cloud.synchronize() }
    }

    /// Takes iCloud's values for `keys` (all synced keys by default); true when
    /// any local value changed, so the app can reload.
    @discardableResult
    public func pull(_ keys: [String]? = nil) -> Bool {
        var changed = false
        for key in keys ?? Self.keys where Self.keys.contains(key) {
            guard let value = cloud.object(forKey: key), !Self.same(value, local.object(forKey: key)) else { continue }
            local.set(value, forKey: key)
            changed = true
        }
        return changed
    }

    private static func same(_ lhs: Any?, _ rhs: Any?) -> Bool {
        (lhs as? NSObject) == (rhs as? NSObject)
    }
}
