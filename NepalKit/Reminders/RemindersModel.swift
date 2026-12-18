// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore
import Observation

/// Which reminders the person wants, and keeping the pending ones up to date
/// as events, followed festivals and the day change.
@MainActor
@Observable
final class RemindersModel {
    var remindsHolidays: Bool {
        didSet { store?.remindsHolidays = remindsHolidays; scheduleChanged() }
    }
    var remindsFestivals: Bool {
        didSet { store?.remindsFestivals = remindsFestivals; scheduleChanged() }
    }
    var remindsBirthdays: Bool {
        didSet { store?.remindsBirthdays = remindsBirthdays; scheduleChanged() }
    }
    var remindsCallWindow: Bool {
        didSet { store?.remindsCallWindow = remindsCallWindow; scheduleChanged() }
    }
    var remindsDailyBrief: Bool {
        didSet { store?.remindsDailyBrief = remindsDailyBrief; scheduleChanged() }
    }
    /// When the morning brief comes, in minutes after midnight.
    var dailyBriefMinute: Int {
        didSet { store?.dailyBriefMinute = dailyBriefMinute; scheduleChanged() }
    }
    private(set) var scheduled: [ReminderRequest] = []

    private let scheduler: any ReminderScheduling
    private let store: SettingsStore?
    private let personalEvents: PersonalEventsModel?
    private let festivals: FestivalsModel?
    private let family: FamilyClocksModel?
    private let appleCalendar: AppleCalendarModel?
    private let settings: DisplaySettingsModel
    @ObservationIgnored private var pending: Task<Void, Never>?

    init(
        scheduler: any ReminderScheduling, settings: DisplaySettingsModel, store: SettingsStore? = nil,
        personalEvents: PersonalEventsModel? = nil, festivals: FestivalsModel? = nil, family: FamilyClocksModel? = nil,
        appleCalendar: AppleCalendarModel? = nil
    ) {
        self.scheduler = scheduler
        self.settings = settings
        self.store = store
        self.personalEvents = personalEvents
        self.festivals = festivals
        self.family = family
        self.appleCalendar = appleCalendar
        remindsHolidays = store?.remindsHolidays ?? true
        remindsFestivals = store?.remindsFestivals ?? true
        remindsBirthdays = store?.remindsBirthdays ?? true
        remindsCallWindow = store?.remindsCallWindow ?? false
        remindsDailyBrief = store?.remindsDailyBrief ?? false
        dailyBriefMinute = store?.dailyBriefMinute ?? 7 * 60
    }

    /// The brief's time as a date picker shows it: today at that time.
    var dailyBriefTime: Date {
        get { Calendar.current.startOfDay(for: .now).addingTimeInterval(Double(dailyBriefMinute) * 60) }
        set {
            let parts = Calendar.current.dateComponents([.hour, .minute], from: newValue)
            dailyBriefMinute = (parts.hour ?? 7) * 60 + (parts.minute ?? 0)
        }
    }

    /// Takes the reminder switches saved elsewhere, such as by another Mac.
    func reload() {
        guard let store else { return }
        if store.remindsHolidays != remindsHolidays { remindsHolidays = store.remindsHolidays }
        if store.remindsFestivals != remindsFestivals { remindsFestivals = store.remindsFestivals }
        if store.remindsBirthdays != remindsBirthdays { remindsBirthdays = store.remindsBirthdays }
    }

    var planner: ReminderPlanner {
        ReminderPlanner(
            remindsHolidays: remindsHolidays, remindsFestivals: remindsFestivals, remindsBirthdays: remindsBirthdays,
            remindsCallWindow: remindsCallWindow, familyZones: family?.members.map(\.timeZone) ?? [],
            followedFestivals: festivals?.followed ?? [], briefMinute: remindsDailyBrief ? dailyBriefMinute : nil
        )
    }

    /// Replaces the pending reminders with a fresh plan. It asks for
    /// permission only when `asking`, which a switch the person turned on,
    /// or onboarding, passes; otherwise it waits until it has been given.
    func reschedule(now: Date = .now, asking: Bool = false) async {
        await Performance.measure("Reschedule reminders") { await plan(now: now, asking: asking) }
    }

    private func plan(now: Date, asking: Bool) async {
        var planner = planner
        if remindsDailyBrief, let appleCalendar, let today = GregorianDate.today(now: now, timeZone: settings.timeZone) {
            planner.appleEvents = appleCalendar.events(from: today, days: ReminderPlanner.briefDays, timeZone: settings.timeZone)
        }
        let plan = planner.plan(
            events: personalEvents?.events ?? [], now: now, timeZone: settings.timeZone, settings: settings.settings
        )
        if !plan.isEmpty {
            let allowed = await scheduler.isAuthorized()
            let granted = allowed == nil && asking ? await scheduler.requestAuthorization() : allowed ?? false
            guard granted else {
                scheduled = []
                return
            }
        }
        await scheduler.replace(with: plan)
        scheduled = plan
    }

    /// How often the plan is refreshed with nothing else changing, so new days come into it.
    static let refreshInterval: Duration = .seconds(6 * 3600)

    /// How long after a change the plan waits for more, so a burst of changes
    /// (an iCloud sync, a calendar import) is planned once.
    static let settleInterval: Duration = .milliseconds(500)

    /// Reschedules now, and again whenever events, followed festivals or the
    /// settings change, or the refresh interval passes, until cancelled.
    func keepScheduled(refreshEvery interval: Duration = refreshInterval, settle: Duration = settleInterval) async {
        var changedLastTime = false
        while !Task.isCancelled {
            if changedLastTime { try? await Task.sleep(for: settle) }
            let changed = AsyncStream<Void> { continuation in
                withObservationTracking {
                    _ = personalEvents?.events
                    _ = festivals?.followed
                    _ = family?.members
                    _ = appleCalendar?.revision
                    _ = settings.settings
                    _ = settings.timeReference
                } onChange: {
                    continuation.yield()
                    continuation.finish()
                }
            }
            await reschedule()
            changedLastTime = await withTaskGroup(of: Bool.self) { group in
                group.addTask { for await _ in changed { return true }; return false }
                group.addTask { try? await Task.sleep(for: interval); return false }
                let changed = await group.next() ?? false
                group.cancelAll()
                return changed
            }
        }
    }

    private func scheduleChanged() {
        pending?.cancel()
        pending = Task { await reschedule(asking: true) }
    }
}
