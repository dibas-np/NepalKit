// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore
import Observation
import os
import SwiftData

/// The person's saved events and where they fall on the days the calendar shows.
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
        try? context.save()
        reload()
        return event
    }

    /// Shows or stops showing `event`'s dates in the NepalKit calendar.
    func setShowsInAppleCalendar(_ shows: Bool, for event: PersonalEvent) {
        event.showsInAppleCalendar = shows
        try? context.save()
        reload()
    }

    func delete(_ event: PersonalEvent) {
        context.delete(event)
        try? context.save()
        reload()
    }

    /// Works out the events' dates from `first` through `last`.
    func load(from first: BikramSambatDate, through last: BikramSambatDate) {
        loaded = first ... last
        place()
    }

    func events(on day: BikramSambatDate) -> [PersonalEvent] {
        eventsByDay[day] ?? []
    }

    /// Where the events fall from `first` through `last`, without changing the
    /// days this model has loaded for the calendar window.
    func byDay(from first: BikramSambatDate, through last: BikramSambatDate) -> [BikramSambatDate: [PersonalEvent]] {
        let range = first ... last
        var byDay: [BikramSambatDate: [PersonalEvent]] = [:]
        for event in events {
            // A monthly date can fall twice in the six weeks a month grid shows.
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
