// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore
import Observation
import os
import SwiftData

@MainActor
@Observable
final class PersonalEventsModel {
    private(set) var events: [PersonalEvent] = []
    private(set) var eventsByDay: [BikramSambatDate: [PersonalEvent]] = [:]

    private let container: ModelContainer
    private let dataset: CalendarDataset
    @ObservationIgnored private var loaded: ClosedRange<BikramSambatDate>?

    private var context: ModelContext { container.mainContext }

    init(container: ModelContainer, dataset: CalendarDataset = AppData.dataset) {
        self.container = container
        self.dataset = dataset
        reload()
        Task { [weak self] in
            for await _ in LocalStore.remoteChanges() {
                guard let self else { return }
                reload()
            }
        }
    }

    @discardableResult
    func add(_ draft: EventDraft) -> PersonalEvent {
        let event = draft.makeEvent()
        context.insert(event)
        context.saveOrLog()
        reload()
        return event
    }

    func setShowsInAppleCalendar(_ shows: Bool, for event: PersonalEvent) {
        event.showsInAppleCalendar = shows
        context.saveOrLog()
        reload()
    }

    func setShowsOnWatch(_ shows: Bool, for event: PersonalEvent) {
        event.showsOnWatch = shows
        context.saveOrLog()
        reload()
    }

    func delete(_ event: PersonalEvent) {
        context.delete(event)
        context.saveOrLog()
        reload()
    }

    func load(from first: BikramSambatDate, through last: BikramSambatDate) {
        loaded = first ... last
        place()
    }

    func events(on day: BikramSambatDate) -> [PersonalEvent] {
        eventsByDay[day] ?? []
    }

    func byDay(from first: BikramSambatDate, through last: BikramSambatDate) -> [BikramSambatDate: [PersonalEvent]] {
        let range = first ... last
        var byDay: [BikramSambatDate: [PersonalEvent]] = [:]
        for event in events {
            for date in event.nextDates(from: first, count: 3, in: dataset) where range.contains(date) {
                byDay[date, default: []].append(event)
            }
        }
        return byDay
    }

    private func reload() {
        events = Performance.measure("Fetch own events") {
            (try? context.fetch(FetchDescriptor<PersonalEvent>(sortBy: [SortDescriptor(\.createdAt)]))) ?? []
        }
        place()
    }

    private func place() {
        guard let loaded else { return }
        let interval = Performance.signposter.beginInterval("Place own events")
        defer { Performance.signposter.endInterval("Place own events", interval) }
        eventsByDay = byDay(from: loaded.lowerBound, through: loaded.upperBound)
    }
}
