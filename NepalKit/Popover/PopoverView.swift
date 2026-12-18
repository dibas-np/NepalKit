// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppKit
import SwiftUI
import NepalKitCore
import NepalKitTools

enum PopoverDestination: String, CaseIterable {
    case today
    case month
    case convert
    case clocks

    var title: String {
        switch self {
        case .today: Strings.todayLabel
        case .month: Strings.monthLabel
        case .convert: Strings.converterLabel
        case .clocks: Strings.clocksLabel
        }
    }
}

struct PopoverView: View {
    let settings: DisplaySettingsModel
    let clock: ClockModel
    let converter: ConverterModel
    let monthGrid: MonthGridModel
    @Environment(\.openSettings) private var openSettings
    @Environment(\.openWindow) private var openWindow
    let dataset: CalendarDataset
    let updates: UpdateCheckModel
    var appleCalendar: AppleCalendarModel?
    var family: FamilyClocksModel?
    /// The calendar window, where an answer from Ask NepalKit opens.
    var calendarWindow: CalendarWindowModel?
    @State private var destination: PopoverDestination = .today
    let close: () -> Void

    static let popoverWidth: CGFloat = 340

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            DestinationTabs(selection: $destination)

            ZStack(alignment: .topLeading) {
                TodayDestination(
                    clock: clock, settings: settings.settings, newDayStart: settings.newDayStart, dataset: dataset,
                    openCalendar: {
                        close()
                        openWindow(id: CalendarWindow.id)
                    },
                    ask: calendarWindow?.ask,
                    show: { date in
                        calendarWindow?.go(to: date)
                        close()
                        WindowPresentation.present { openWindow(id: CalendarWindow.id) }
                    }
                )
                .destinationLayer(isShowing: destination == .today)

                MonthGridView(
                    model: monthGrid, settings: settings.settings, clock: clock, appleCalendar: appleCalendar,
                    isActive: destination == .month, personalEvents: calendarWindow?.personalEvents
                )
                .destinationLayer(isShowing: destination == .month)

                PopoverConverter(
                    model: converter, settings: settings.settings, appleCalendar: appleCalendar,
                    tools: { [settings] in
                        GregorianDate.today(timeZone: settings.timeZone).map { CalendarTools(today: $0, dataset: dataset) }
                    }
                )
                .destinationLayer(isShowing: destination == .convert)

                ClocksDestination(clock: clock, digits: settings.settings.digits, family: family)
                    .destinationLayer(isShowing: destination == .clocks)
            }
            .animation(.default, value: destination)
        }
        .padding()
        .frame(width: Self.popoverWidth)
        .frame(maxWidth: .infinity, alignment: .leading)
        .task { await clock.refreshWhileVisible() }

        PopoverFooter(openSettings: { openSettings() }, updates: updates)
    }
}

extension View {
    fileprivate func destinationLayer(isShowing: Bool) -> some View {
        opacity(isShowing ? 1 : 0)
            .allowsHitTesting(isShowing)
            .disabled(!isShowing)
            .accessibilityHidden(!isShowing)
    }
}

#if DEBUG
#Preview("Popover") {
    PopoverView(
        settings: .preview,
        clock: ClockModel(now: AppData.previewInstant, refreshes: false),
        converter: ConverterModel(now: AppData.previewInstant),
        monthGrid: MonthGridModel(now: AppData.previewInstant),
        dataset: AppData.dataset,
        updates: UpdateCheckModel(service: PreviewUpdateService()),
        calendarWindow: CalendarWindowModel(
            grid: MonthGridModel(now: AppData.previewInstant),
            ask: AskModel(timeZone: { .nepal }, now: { AppData.previewInstant })
        ),
        close: {}
    )
    .padding()
}

#Preview("Popover, update available") {
    PopoverView(
        settings: .preview,
        clock: ClockModel(now: AppData.previewInstant, refreshes: false),
        converter: ConverterModel(now: AppData.previewInstant),
        monthGrid: MonthGridModel(now: AppData.previewInstant),
        dataset: AppData.dataset,
        updates: UpdateCheckModel(service: PreviewUpdateService(reporting: .updateAvailable)),
        close: {}
    )
    .padding()
}
#endif
