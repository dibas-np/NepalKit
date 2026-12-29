// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore
import Observation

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
    @ObservationIgnored private(set) var pending: Task<Void, Never>?
    @ObservationIgnored private var reloading = false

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

    var dailyBriefTime: Date {
        get { Calendar.current.date(bySettingHour: dailyBriefMinute / 60, minute: dailyBriefMinute % 60, second: 0, of: .now) ?? .now }
        set {
            let parts = Calendar.current.dateComponents([.hour, .minute], from: newValue)
            dailyBriefMinute = (parts.hour ?? 7) * 60 + (parts.minute ?? 0)
        }
    }

    func reload() {
        guard let store else { return }
        // A switch turned on elsewhere doesn't ask for permission here.
        reloading = true
        defer { reloading = false }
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

    static let refreshInterval: Duration = .seconds(6 * 3600)

    static let settleInterval: Duration = .milliseconds(500)

    func keepScheduled(refreshEvery interval: Duration = refreshInterval, settle: Duration = settleInterval) async {
        var changedLastTime = false
        while !Task.isCancelled {
            if changedLastTime { try? await Task.sleep(for: settle) }
            let changed = AsyncStream<Void> { continuation in
                withObservationTracking {
                    _ = personalEvents?.revision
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
        let asking = !reloading
        pending = Task { await reschedule(asking: asking) }
    }
}
