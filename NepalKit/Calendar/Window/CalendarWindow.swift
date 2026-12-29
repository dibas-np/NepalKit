// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import NepalKitStore
import SwiftUI

struct CalendarWindow: View {
    static let id = "calendar"

    @Bindable var model: CalendarWindowModel
    let settings: DisplaySettingsModel
    @FocusState private var calendarIsFocused: Bool

    var body: some View {
        NavigationSplitView {
            CalendarSidebar(model: model, settings: settings.settings)
                .navigationSplitViewColumnWidth(min: 200, ideal: 230, max: 300)
        } detail: {
            CalendarDetail(model: model, settings: settings.settings)
                // Focused when the window opens, so ⌘V can paste a picture
                // before anything is clicked; `.edit` works without Full Keyboard Access.
                .focusable(interactions: .edit)
                .focusEffectDisabled()
                .focused($calendarIsFocused)
                .defaultFocus($calendarIsFocused, true)
                .onDeleteCommand { model.deleteSelectedEvent() }
                .navigationTitle(model.title(settings: settings.settings))
                .navigationSubtitle(model.subtitle(settings: settings.settings))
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
        .onChange(of: model.grid.timeZone) { model.loadEvents() }
        .task(id: model.itemToOpen) { await showItemToOpen() }
        .sheet(isPresented: $model.showsNewEventSheet, onDismiss: { model.startedEvent = nil }, content: {
            NewEventSheet(
                draft: model.newEventDraft(), today: model.grid.today ?? model.newEventDraft().date,
                settings: settings.settings,
                add: { draft in Task { await model.addEvent(draft, settings: settings.settings) } }
            )
        })
        .sheet(isPresented: Binding(get: { model.paper?.isShowing == true }, set: { if !$0 { model.paper?.dismiss() } })) {
            if let paper = model.paper {
                PaperImportSheet(
                    model: paper, settings: settings.settings, canAddToAppleCalendar: model.appleCalendar?.canRead == true,
                    add: { drafts in Task { await model.addEvents(drafts, settings: settings.settings) } }
                )
            }
        }
        .modifier(EventChanges(model: model, settings: settings.settings))
        .dropDestination(for: PaperPicture.self) { pictures, _ in
            guard let paper = model.paper, model.personalEvents != nil, let picture = pictures.first else { return false }
            Task { await paper.read(picture) }
            return true
        } isTargeted: { isTargeted in
            if isTargeted, let paper = model.paper { Task { await paper.prepare() } }
        }
        .pasteDestination(for: PaperPicture.self) { pictures in
            guard let paper = model.paper, model.personalEvents != nil, let picture = pictures.first else { return }
            Task { await paper.read(picture) }
        }
        .onOpenURL { url in
            if case .calendar(let date) = AppLink(url) { model.open(date) }
        }
        .onDisappear {
            model.hideDetails()
            DockPresence.shared.windowClosed()
        }
    }

    /// A reopened window gets its toolbar just after it appears, and AppKit closes the
    /// window's popovers when it does, so the details wait for the toolbar.
    private func showItemToOpen() async {
        guard model.itemToOpen != nil else { return }
        for _ in 0 ..< 100 {
            if let window = NSApp.keyWindow, window.identifier?.rawValue.hasPrefix(Self.id) == true, window.toolbar?.isVisible == true { break }
            guard (try? await Task.sleep(for: .milliseconds(20))) != nil else { return }
        }
        model.showItemToOpen()
    }
}

private struct CalendarDetail: View {
    let model: CalendarWindowModel
    let settings: DisplaySettings

    var body: some View {
        switch model.viewMode {
        case .day: CalendarTimeGrid(model: model, days: model.shownDay.map { [$0] } ?? [], settings: settings)
        case .week: CalendarTimeGrid(model: model, days: model.shownWeek, settings: settings)
        case .month: CalendarMonthView(model: model, settings: settings)
        case .year: CalendarYearView(model: model, settings: settings)
        }
    }
}

#if DEBUG
final class PreviewCalendarSource: AppleCalendarSource {
    var access: CalendarAccess = .fullAccess
    var changeNotification: Notification.Name { Notification.Name("PreviewCalendarSourceChanged") }
    func requestFullAccess() async -> Bool { true }
    func canChange(_ event: AppleCalendarEvent) -> Bool { true }
    func change(_ event: AppleCalendarEvent, to edit: AppleEventEdit) throws {}
    func remove(_ event: AppleCalendarEvent) throws {}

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

    func details(of event: AppleCalendarEvent) -> AppleEventDetails? { nil }
    func copies(from start: Date, to end: Date) -> [SavedCopy] { [] }
    func save(_ copy: CalendarCopy) throws {}
    func removeCopy(_ id: String) throws {}
}

@MainActor private func previewWindow(_ mode: CalendarViewMode) -> some View {
    let model = CalendarWindowModel(
        grid: MonthGridModel(now: AppData.previewInstant),
        appleCalendar: AppleCalendarModel(source: PreviewCalendarSource())
    )
    model.viewMode = mode
    return CalendarWindow(model: model, settings: .preview)
        .frame(width: 1100, height: 720)
}

#Preview("Calendar window") { previewWindow(.month) }
#Preview("Week") { previewWindow(.week) }
#Preview("Year") { previewWindow(.year) }
#endif
