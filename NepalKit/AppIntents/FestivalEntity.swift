// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppIntents
import CoreSpotlight
import NepalKitCore
import NepalKitStore

/// A festival, by its English name, for Siri, Shortcuts and Spotlight.
struct FestivalEntity: AppEntity, IndexedEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Festival"
    static let defaultQuery = FestivalEntityQuery()

    let id: String
    let nepali: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(id)", subtitle: "\(nepali)")
    }

    /// Every festival from `today` to the end of the data, once each, soonest first.
    static func upcoming(from today: GregorianDate?) -> [FestivalEntity] {
        guard let today else { return [] }
        var seen: Set<String> = []
        return UpcomingObservances.next(800, after: today, horizon: 800)
            .flatMap(\.festivals)
            .filter { seen.insert($0.english).inserted }
            .map { FestivalEntity(id: $0.english, nepali: $0.nepali) }
    }

    static func upcoming(now: Date = .now) -> [FestivalEntity] {
        upcoming(from: GregorianDate.today(now: now, timeZone: SettingsStore().timeReference.timeZone))
    }
}

struct FestivalEntityQuery: EntityStringQuery {
    func entities(for identifiers: [FestivalEntity.ID]) async throws -> [FestivalEntity] {
        let known = FestivalEntity.upcoming()
        return identifiers.compactMap { id in known.first { $0.id == id } }
    }

    func entities(matching string: String) async throws -> [FestivalEntity] {
        FestivalEntity.upcoming().filter { $0.id.localizedStandardContains(string) || $0.nepali.localizedStandardContains(string) }
    }

    func suggestedEntities() async throws -> [FestivalEntity] {
        FestivalEntity.upcoming()
    }
}
