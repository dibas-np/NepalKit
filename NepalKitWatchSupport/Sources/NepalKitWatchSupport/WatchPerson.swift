// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitStore
import SwiftData

/// Someone in family clocks, as the Watch shows them.
public struct WatchPerson: Hashable, Sendable {
    public let name: String
    public let city: String
    public let timeZone: TimeZone

    public init(name: String, city: String, timeZone: TimeZone) {
        self.name = name
        self.city = city
        self.timeZone = timeZone
    }

    /// The store on this Watch, opened once.
    @MainActor private static let container = try? LocalStore.container()

    /// The family saved on this Watch, in order.
    @MainActor
    public static func stored() -> [WatchPerson] {
        stored(in: container)
    }

    /// The family in `container`, in order, or nobody while the store can't open.
    @MainActor
    public static func stored(in container: ModelContainer?) -> [WatchPerson] {
        let members = (try? container?.mainContext.fetch(FetchDescriptor<FamilyMember>(sortBy: [SortDescriptor(\.order)]))) ?? []
        return members.map { WatchPerson(name: $0.name, city: $0.city, timeZone: $0.timeZone) }
    }
}
