// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import SwiftUI

struct CalendarWindow: View {
    static let id = "calendar"

    @Bindable var model: CalendarWindowModel
    let settings: DisplaySettingsModel

    var body: some View {
        NavigationSplitView {
            CalendarSidebar(model: model, settings: settings.settings)
                .navigationSplitViewColumnWidth(min: 200, ideal: 230, max: 300)
        } detail: {
            CalendarMonthView(model: model, settings: settings.settings)
                .navigationTitle(model.grid.title(settings: settings.settings))
                .navigationSubtitle(model.grid.gregorianSpan(settings: settings.settings) ?? "")
                .toolbar { CalendarToolbar(model: model) }
                .inspector(isPresented: $model.showsInspector) {
                    DayInspector(model: model, settings: settings.settings)
                        .inspectorColumnWidth(min: 240, ideal: 280, max: 360)
                }
        }
        .frame(minWidth: 760, minHeight: 520)
        .background {
            TimelineView(MidnightSchedule(timeZone: model.grid.timeZone)) { context in
                Color.clear.onChange(of: context.date) { _, now in model.refreshToday(now: now) }
            }
        }
        .onAppear {
            DockPresence.shared.windowOpened()
            model.refreshToday(now: .now)
        }
        .task(id: model.grid.shown) { model.loadEvents() }
        .task { await model.appleCalendar?.watchChanges() }
        .onDisappear { DockPresence.shared.windowClosed() }
    }
}

#if DEBUG
/// Two calendars with an event today and a trip across the next three days.
final class PreviewCalendarSource: AppleCalendarSource {
    var access: CalendarAccess = .fullAccess
    var changeNotification: Notification.Name { Notification.Name("PreviewCalendarSourceChanged") }
    func requestFullAccess() async -> Bool { true }
    func add(_ event: CalendarEvent) throws {}

    func calendars() -> [AppleCalendarInfo] {
        [AppleCalendarInfo(id: "home", title: "Home", color: .blue), AppleCalendarInfo(id: "work", title: "Work", color: .green)]
    }

    func events(from start: Date, to end: Date, calendarIDs: Set<String>) -> [AppleCalendarEvent] {
        let today = Calendar.current.startOfDay(for: .now)
        return [
            AppleCalendarEvent(
                id: "call", title: "Call home", calendarID: "home", color: .blue,
                start: today.addingTimeInterval(19 * 3600), end: today.addingTimeInterval(20 * 3600), isAllDay: false
            ),
            AppleCalendarEvent(
                id: "trip", title: "Pokhara trip", calendarID: "work", color: .green,
                start: today.addingTimeInterval(86_400), end: today.addingTimeInterval(4 * 86_400), isAllDay: true
            ),
        ].filter { calendarIDs.contains($0.calendarID) }
    }
}

#Preview("Calendar window") {
    CalendarWindow(
        model: CalendarWindowModel(
            grid: MonthGridModel(now: AppData.previewInstant),
            appleCalendar: AppleCalendarModel(source: PreviewCalendarSource())
        ),
        settings: .preview
    )
        .frame(width: 1100, height: 720)
}
#endif
