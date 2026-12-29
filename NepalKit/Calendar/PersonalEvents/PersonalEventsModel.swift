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
    /// Changes with every reload. An edited event is the same object, so `events` alone looks unchanged.
    private(set) var revision = 0

    private let container: ModelContainer
    private let dataset: CalendarDataset
    @ObservationIgnored private var loaded: (days: ClosedRange<BikramSambatDate>, timeZone: TimeZone)?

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

    func change(_ event: PersonalEvent, to draft: EventDraft) {
        draft.update(event)
        context.saveOrLog()
        reload()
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

    func load(from first: BikramSambatDate, through last: BikramSambatDate, in timeZone: TimeZone = .nepal) {
        loaded = (first ... last, timeZone)
        place()
    }

    func events(on day: BikramSambatDate) -> [PersonalEvent] {
        eventsByDay[day] ?? []
    }

    /// Each day's events, all-day ones first and the rest by when they start.
    func byDay(
        from first: BikramSambatDate, through last: BikramSambatDate, in timeZone: TimeZone
    ) -> [BikramSambatDate: [PersonalEvent]] {
        let range = first ... last
        let early = GregorianDate(first, in: dataset)?.advanced(byDays: -2).flatMap { BikramSambatDate($0, in: dataset) } ?? first
        var byDay: [BikramSambatDate: [(event: PersonalEvent, start: Date)]] = [:]
        for event in events {
            for date in event.nextDates(from: event.time == nil ? first : early, count: 4, in: dataset) where date <= last || event.time != nil {
                let span = event.time?.span(startingOn: date, in: dataset)
                let days = span.map { AppleCalendarModel.days(from: $0.start, to: $0.end, in: timeZone).compactMap { BikramSambatDate($0, in: dataset) } }
                for day in days ?? [date] where range.contains(day) {
                    byDay[day, default: []].append((event, span?.start ?? .distantPast))
                }
            }
        }
        return byDay.mapValues { $0.sorted { $0.start < $1.start }.map(\.event) }
    }

    private func reload() {
        events = Performance.measure("Fetch own events") {
            // An empty list would delete every copy in Apple Calendar.
            (try? context.fetch(FetchDescriptor<PersonalEvent>(sortBy: [SortDescriptor(\.createdAt)]))) ?? events
        }
        revision += 1
        place()
    }

    private func place() {
        guard let loaded else { return }
        let interval = Performance.signposter.beginInterval("Place own events")
        defer { Performance.signposter.endInterval("Place own events", interval) }
        eventsByDay = byDay(from: loaded.days.lowerBound, through: loaded.days.upperBound, in: loaded.timeZone)
    }
}
