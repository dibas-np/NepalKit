// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import CoreData
import Foundation
import os
import SwiftData

/// The SwiftData store of personal events and family members, in the App
/// Group's container on the Mac, synced through iCloud when the build is
/// signed for it (CloudSync).
public enum LocalStore {
    public static let models: [any PersistentModel.Type] = [PersonalEvent.self, FamilyMember.self]
    static let fileName = "NepalKit.store"

    /// The store in the shared container, or in the app's own Application
    /// Support when the build can't write the group's (unsigned and test builds).
    public static func storeURL(groupContainer: URL?, fallback: URL = .applicationSupportDirectory) throws -> URL {
        let manager = FileManager.default
        if let groupContainer, (try? manager.createDirectory(at: groupContainer, withIntermediateDirectories: true)) != nil {
            return groupContainer.appending(path: fileName)
        }
        let directory = fallback.appending(path: "NepalKit", directoryHint: .isDirectory)
        try manager.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory.appending(path: fileName)
    }

    /// The app's container, or an in-memory one for tests and previews.
    public static func container(inMemory: Bool = false, syncs: Bool = CloudSync.isEnabled()) throws -> ModelContainer {
        if inMemory {
            return try ModelContainer(
                for: Schema(models), configurations: ModelConfiguration(schema: Schema(models), isStoredInMemoryOnly: true)
            )
        }
        return try container(at: storeURL(groupContainer: AppGroup.containerURL), syncs: syncs)
    }

    /// A container for the store file at `url`, synced through iCloud when
    /// `syncs`. If iCloud can't take the store, it stays on this device.
    public static func container(at url: URL, syncs: Bool = false) throws -> ModelContainer {
        let schema = Schema(models)
        func open(_ database: ModelConfiguration.CloudKitDatabase) throws -> ModelContainer {
            try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, url: url, cloudKitDatabase: database))
        }
        guard syncs else { return try open(.none) }
        do {
            return try open(CloudSync.database(syncs: true))
        } catch {
            let failure = error as NSError
            log.error("""
            iCloud couldn't take the store, keeping it on this device: \(failure.domain, privacy: .public) \(failure.code, privacy: .public), \
            \(error, privacy: .private)
            """)
            return try open(.none)
        }
    }

    private static let log = Logger(subsystem: "com.dibas.NepalKit.NepalKit", category: "Sync")

    /// Each change iCloud brings into a store, so a model can fetch again.
    public static func remoteChanges() -> NotificationCenter.Notifications {
        NotificationCenter.default.notifications(named: .NSPersistentStoreRemoteChange)
    }
}
