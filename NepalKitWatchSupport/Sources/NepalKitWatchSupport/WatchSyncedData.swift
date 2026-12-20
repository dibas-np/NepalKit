// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitStore
import Observation
import SwiftData

/// The family and events iCloud brings to this Watch from the Mac.
@MainActor
@Observable
public final class WatchSyncedData {
    /// The Watch's store, opened once: opening it also starts iCloud's import.
    public static let shared = WatchSyncedData(container: try? LocalStore.container())

    /// Whether this build is signed to sync through iCloud.
    public static var syncs: Bool { CloudSync.isEnabled() }

    public private(set) var people: [WatchPerson] = []
    public private(set) var events: [WatchEvent] = []

    @ObservationIgnored private let container: ModelContainer?
    @ObservationIgnored private var observing: Task<Void, Never>?

    public init(container: ModelContainer?) {
        self.container = container
        reload()
    }

    /// Fetches again; true when anything changed.
    @discardableResult
    public func reload() -> Bool {
        let people = WatchPerson.stored(in: container)
        let events = WatchEvent.stored(in: container)
        guard people != self.people || events != self.events else { return false }
        self.people = people
        self.events = events
        return true
    }

    /// Fetches again each time iCloud changes the store, and runs `changed`
    /// when that changed what the Watch shows. A burst of changes during an
    /// import calls it only for the fetches that differ.
    public func observe(changed: @escaping @MainActor () -> Void) {
        guard observing == nil else { return }
        let changes = LocalStore.remoteChanges()
        observing = Task { [weak self] in
            for await _ in changes {
                guard let self else { return }
                if reload() { changed() }
            }
        }
    }
}
