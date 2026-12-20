// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation

/// Where synced settings live: iCloud key-value storage, or a fake in tests.
public protocol SettingsCloud: AnyObject {
    var dictionaryRepresentation: [String: Any] { get }
    func object(forKey key: String) -> Any?
    func set(_ value: Any?, forKey key: String)
    @discardableResult func synchronize() -> Bool
}

extension NSUbiquitousKeyValueStore: SettingsCloud {}

/// Copies the settings a person expects on every device between this device's
/// defaults and iCloud. Settings about one machine, such as the menu bar's
/// format or hidden calendars, stay local.
///
/// Followed festivals are one iCloud key each, so following on two devices at
/// once can't overwrite either list; iCloud settles each key on its own.
///
/// Runs only in builds signed for iCloud (CloudSync).
public struct SettingsMirror {
    public static let keys = [
        SharedSettings.digitScriptKey, SharedSettings.monthNameStyleKey,
        SharedSettings.remindsHolidaysKey, SharedSettings.remindsFestivalsKey, SharedSettings.remindsBirthdaysKey,
    ]
    public static let followPrefix = "follows."
    static let followsSyncedKey = "followedFestivalsByKey"

    private let local: UserDefaults
    private let cloud: SettingsCloud

    public init(local: UserDefaults, cloud: SettingsCloud) {
        self.local = local
        self.cloud = cloud
    }

    /// Pulls, pushes, then keeps `local` and iCloud in step while the app
    /// runs. `reload` runs after a pull changes a setting here.
    @MainActor
    public static func start(local: UserDefaults, reload: @escaping @MainActor () -> Void) {
        let cloud = NSUbiquitousKeyValueStore.default
        let mirror = SettingsMirror(local: local, cloud: cloud)
        cloud.synchronize()
        if mirror.pull() { reload() }
        mirror.push()
        Task {
            let changes = NotificationCenter.default.notifications(named: NSUbiquitousKeyValueStore.didChangeExternallyNotification)
            for await note in changes where mirror.pull(note.userInfo?[NSUbiquitousKeyValueStoreChangedKeysKey] as? [String]) {
                reload()
            }
        }
        Task {
            for await _ in NotificationCenter.default.notifications(named: UserDefaults.didChangeNotification) {
                mirror.push()
            }
        }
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
        if let follows = local.stringArray(forKey: SharedSettings.followedFestivalsKey) {
            let mine = Set(follows), sent = Self.follows(in: synced)
            for name in mine.subtracting(sent) { cloud.set(true, forKey: Self.followPrefix + name) }
            for name in sent.subtracting(mine) { cloud.set(nil, forKey: Self.followPrefix + name) }
            if mine != sent { synced[Self.followsSyncedKey] = mine.sorted() }
        }
        guard !Self.same(synced as NSDictionary, lastSynced as NSDictionary) else { return }
        local.set(synced, forKey: Self.lastSyncedKey)
        cloud.synchronize()
    }

    /// Takes iCloud's values for `keys` (all synced keys by default); true when
    /// any local value changed, so the app can reload. A setting changed here
    /// since the last sync, such as while the app wasn't running, is kept for
    /// `push` to send rather than undone.
    @discardableResult
    public func pull(_ keys: [String]? = nil) -> Bool {
        var changed = false
        var synced = lastSynced
        for key in keys ?? Self.keys where Self.keys.contains(key) {
            guard let value = cloud.object(forKey: key) else { continue }
            if let sent = synced[key], let mine = local.object(forKey: key), !Self.same(mine, sent) { continue }
            synced[key] = value
            guard !Self.same(value, local.object(forKey: key)) else { continue }
            local.set(value, forKey: key)
            changed = true
        }
        if keys?.contains(where: { $0.hasPrefix(Self.followPrefix) || $0 == SharedSettings.followedFestivalsKey }) ?? true,
           pullFollows(into: &synced) {
            changed = true
        }
        if !Self.same(synced as NSDictionary, lastSynced as NSDictionary) {
            local.set(synced, forKey: Self.lastSyncedKey)
        }
        return changed
    }

    /// Takes festivals followed or unfollowed on other devices since the last
    /// sync, keeping this device's own changes for `push` to send.
    private func pullFollows(into synced: inout [String: Any]) -> Bool {
        let inCloud = Set(cloud.dictionaryRepresentation.keys.filter { $0.hasPrefix(Self.followPrefix) }.map {
            String($0.dropFirst(Self.followPrefix.count))
        })
        let known = Self.follows(in: synced)
        // Builds before one key per festival kept a single list; it is read as follows to add.
        let earlier = inCloud.isEmpty ? Set(cloud.object(forKey: SharedSettings.followedFestivalsKey) as? [String] ?? []) : []
        let current = local.stringArray(forKey: SharedSettings.followedFestivalsKey) ?? []
        let removed = known.subtracting(inCloud)
        let added = inCloud.union(earlier).subtracting(known).subtracting(current)
        synced[Self.followsSyncedKey] = inCloud.sorted()
        guard !added.isEmpty || current.contains(where: removed.contains) else { return false }
        local.set(current.filter { !removed.contains($0) } + added.sorted(), forKey: SharedSettings.followedFestivalsKey)
        return true
    }

    private static func follows(in synced: [String: Any]) -> Set<String> {
        Set(synced[followsSyncedKey] as? [String] ?? [])
    }

    /// The values as last sent or received, to tell local changes from remote ones.
    public static let lastSyncedKey = "settingsMirrorLastSynced"

    private var lastSynced: [String: Any] {
        local.dictionary(forKey: Self.lastSyncedKey) ?? [:]
    }

    private static func same(_ lhs: Any?, _ rhs: Any?) -> Bool {
        (lhs as? NSObject) == (rhs as? NSObject)
    }
}
