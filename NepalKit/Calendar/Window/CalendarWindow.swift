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
        .onDisappear { DockPresence.shared.windowClosed() }
    }
}

#if DEBUG
#Preview("Calendar window") {
    CalendarWindow(model: CalendarWindowModel(grid: MonthGridModel(now: AppData.previewInstant)), settings: .preview)
        .frame(width: 1100, height: 720)
}
#endif
