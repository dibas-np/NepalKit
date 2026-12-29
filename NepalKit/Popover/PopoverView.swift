// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppKit
import SwiftUI
import NepalKitCore
import NepalKitTools

struct PopoverView: View {
    let settings: DisplaySettingsModel
    let clock: ClockModel
    let converter: ConverterModel
    let monthGrid: MonthGridModel
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openURL) private var openURL
    let dataset: CalendarDataset
    let updates: UpdateCheckModel
    var appleCalendar: AppleCalendarModel?
    var family: FamilyClocksModel?
    var calendarWindow: CalendarWindowModel?
    var starPrompt: StarPromptModel?
    @State private var destination: PopoverDestination = .today
    let close: () -> Void

    static let popoverWidth: CGFloat = 340

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            DestinationTabs(selection: $destination)

            ZStack(alignment: .topLeading) {
                VStack(alignment: .leading, spacing: 12) {
                    TodayDestination(
                        clock: clock, settings: settings.settings, newDayStart: settings.newDayStart, dataset: dataset,
                        openCalendar: {
                            close()
                            openWindow(id: CalendarWindow.id)
                        },
                        ask: calendarWindow?.ask,
                        show: { date in
                            calendarWindow?.go(to: date)
                            showCalendar()
                        },
                        isActive: destination == .today, appleCalendar: appleCalendar,
                        personalEvents: calendarWindow?.personalEvents, openEvent: open
                    )
                    if let starPrompt, showsStarPrompt {
                        StarPromptCard(
                            star: {
                                starPrompt.answer()
                                close()
                                openURL(AppMetadata.repositoryURL)
                            },
                            dismiss: starPrompt.answer
                        )
                    }
                }
                .modifier(DestinationLayer(isShowing: destination == .today))

                MonthGridView(
                    model: monthGrid, settings: settings.settings, clock: clock, appleCalendar: appleCalendar,
                    isActive: destination == .month, personalEvents: calendarWindow?.personalEvents, openEvent: open,
                    newEvent: newEvent
                )
                .modifier(DestinationLayer(isShowing: destination == .month))

                PopoverConverter(
                    model: converter, settings: settings.settings, newEvent: newEvent,
                    tools: { [settings] in
                        GregorianDate.today(timeZone: settings.timeZone).map { CalendarTools(today: $0, dataset: dataset) }
                    }
                )
                .modifier(DestinationLayer(isShowing: destination == .convert))

                ClocksDestination(clock: clock, digits: settings.settings.digits, family: family)
                    .modifier(DestinationLayer(isShowing: destination == .clocks))
            }
            .animation(.default, value: destination)
        }
        .padding()
        .frame(width: Self.popoverWidth)
        .frame(maxWidth: .infinity, alignment: .leading)
        .task { await clock.refreshWhileVisible() }

        PopoverFooter(openSettings: { openWindow(id: SettingsView.id) }, updates: updates)
    }

    /// Never beside an update, an update error or the note that today has no date.
    private var showsStarPrompt: Bool {
        starPrompt?.isDue == true && !updates.wantsAttention && clock.todayBSDate(in: dataset) != nil
    }

    private func open(_ item: CalendarItem, on date: BikramSambatDate) {
        calendarWindow?.open(item, on: date)
        showCalendar()
    }

    private var newEvent: ((BikramSambatDate, String) -> Void)? {
        guard let calendarWindow, calendarWindow.personalEvents != nil else { return nil }
        return { date, title in
            calendarWindow.startEvent(on: date, title: title)
            showCalendar()
        }
    }

    private func showCalendar() {
        close()
        WindowPresentation.present { openWindow(id: CalendarWindow.id) }
    }
}

private struct DestinationLayer: ViewModifier {
    let isShowing: Bool

    func body(content: Content) -> some View {
        content
            .opacity(isShowing ? 1 : 0)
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
