// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import SwiftData

/// The SwiftData store of personal events and family members, kept on this
/// device in the App Group's container so the widgets can read it.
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
    public static func container(inMemory: Bool = false) throws -> ModelContainer {
        if inMemory {
            return try ModelContainer(
                for: Schema(models), configurations: ModelConfiguration(schema: Schema(models), isStoredInMemoryOnly: true)
            )
        }
        return try container(at: storeURL(groupContainer: AppGroup.containerURL))
    }

    /// A container for the store file at `url`, kept on this device.
    public static func container(at url: URL) throws -> ModelContainer {
        let schema = Schema(models)
        return try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none))
    }
}
