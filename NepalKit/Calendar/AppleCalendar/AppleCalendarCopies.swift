// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore
import Observation
import os

@MainActor
final class AppleCalendarCopies {
    private let appleCalendar: AppleCalendarModel
    private let personalEvents: PersonalEventsModel
    private let settings: DisplaySettingsModel
    private let dataset: CalendarDataset
    private let now: () -> Date

    static let settleInterval: Duration = .milliseconds(500)

    init(
        appleCalendar: AppleCalendarModel, personalEvents: PersonalEventsModel, settings: DisplaySettingsModel,
        dataset: CalendarDataset = AppData.dataset, now: @escaping () -> Date = { .now }
    ) {
        self.appleCalendar = appleCalendar
        self.personalEvents = personalEvents
        self.settings = settings
        self.dataset = dataset
        self.now = now
    }

    @discardableResult
    func sync() async -> Int {
        let zone = settings.timeZone
        guard let today = GregorianDate.today(now: now(), timeZone: zone) else { return 0 }
        let events = personalEvents.events
        let wanted = CalendarCopies.wanted(events, today: today, settings: settings.settings, dataset: dataset)
        return await Performance.measure("Sync NepalKit calendar") {
            await appleCalendar.syncCopies(wanted, marked: events, today: today, timeZone: zone)
        }
    }

    func keepSynced(settle: Duration = settleInterval) async {
        while !Task.isCancelled {
            let changed = AsyncStream<Void> { continuation in
                withObservationTracking {
                    for event in personalEvents.events {
                        _ = (event.showsInAppleCalendar, event.title, event.date, event.repeatRule, event.tithiNumber)
                    }
                    _ = settings.settings
                } onChange: {
                    continuation.yield()
                    continuation.finish()
                }
            }
            await sync()
            let midnight = settings.timeZone.nextMidnight(after: now()).map { $0.timeIntervalSince(now()) + 60 } ?? 86_400
            let didChange = await withTaskGroup(of: Bool.self) { group in
                group.addTask { for await _ in changed { return true }; return false }
                group.addTask { try? await Task.sleep(for: .seconds(midnight)); return false }
                let first = await group.next() ?? false
                group.cancelAll()
                return first
            }
            if didChange { try? await Task.sleep(for: settle) }
        }
    }
}
