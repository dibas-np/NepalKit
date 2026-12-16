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

    /// Sends what changed on this device since the last sync. A value that only
    /// differs because iCloud changed and hasn't been pulled stays as it is, and
    /// a setting this device never saved is never sent.
    public func push() {
        var synced = lastSynced
        for key in Self.keys {
            guard let value = local.object(forKey: key), !Self.same(value, synced[key]) else { continue }
            cloud.set(value, forKey: key)
            synced[key] = value
        }
        guard !Self.same(synced as NSDictionary, lastSynced as NSDictionary) else { return }
        local.set(synced, forKey: Self.lastSyncedKey)
        cloud.synchronize()
    }

    /// Takes iCloud's values for `keys` (all synced keys by default); true when
    /// any local value changed, so the app can reload.
    @discardableResult
    public func pull(_ keys: [String]? = nil) -> Bool {
        var changed = false
        var synced = lastSynced
        for key in keys ?? Self.keys where Self.keys.contains(key) {
            guard let value = cloud.object(forKey: key) else { continue }
            synced[key] = value
            guard !Self.same(value, local.object(forKey: key)) else { continue }
            local.set(value, forKey: key)
            changed = true
        }
        if !Self.same(synced as NSDictionary, lastSynced as NSDictionary) {
            local.set(synced, forKey: Self.lastSyncedKey)
        }
        return changed
    }

    /// The values as last sent or received, to tell local changes from remote ones.
    static let lastSyncedKey = "settingsMirrorLastSynced"

    private var lastSynced: [String: Any] {
        local.dictionary(forKey: Self.lastSyncedKey) ?? [:]
    }

    private static func same(_ lhs: Any?, _ rhs: Any?) -> Bool {
        (lhs as? NSObject) == (rhs as? NSObject)
    }
}
