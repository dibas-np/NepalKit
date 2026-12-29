// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import AppKit
import NepalKitCore
import os
import SwiftUI

/// SwiftUI's MenuBarExtra has no right-click menu, so this uses an AppKit
/// status item and hosts the SwiftUI views in it.
@MainActor
final class StatusItemController: NSObject {
    private let menuBar: MenuBarModel
    private let settings: DisplaySettingsModel
    private let updates: UpdateCheckModel
    private let clock: ClockModel
    private let converter: ConverterModel
    private let monthGrid: MonthGridModel
    private let appleCalendar: AppleCalendarModel
    private let calendarWindow: CalendarWindowModel
    private let family: FamilyClocksModel?
    private let starPrompt: StarPromptModel
    private var statusItem: NSStatusItem?
    private let popover = NSPopover()
    private lazy var menu = NSHostingMenu(rootView: StatusMenu(
        menuBar: menuBar, settings: settings, updates: updates, calendarWindow: calendarWindow
    ))

    init(
        menuBar: MenuBarModel, settings: DisplaySettingsModel, updates: UpdateCheckModel,
        clock: ClockModel, converter: ConverterModel, monthGrid: MonthGridModel, appleCalendar: AppleCalendarModel,
        calendarWindow: CalendarWindowModel, family: FamilyClocksModel?, starPrompt: StarPromptModel
    ) {
        self.menuBar = menuBar
        self.settings = settings
        self.updates = updates
        self.clock = clock
        self.converter = converter
        self.monthGrid = monthGrid
        self.appleCalendar = appleCalendar
        self.calendarWindow = calendarWindow
        self.family = family
        self.starPrompt = starPrompt
        super.init()
    }

    func install() {
        guard statusItem == nil else { return }
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.target = self
        item.button?.action = #selector(clicked)
        item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        item.button?.imagePosition = .imageLeading
        statusItem = item
        popover.behavior = .transient
        popover.contentViewController = NSHostingController(rootView: PopoverView(
            settings: settings, clock: clock, converter: converter, monthGrid: monthGrid,
            dataset: AppData.dataset, updates: updates, appleCalendar: appleCalendar, family: family,
            calendarWindow: calendarWindow, starPrompt: starPrompt,
            close: { [weak self] in self?.popover.performClose(nil) }
        ))
        updateLabel()
    }

    @objc private func clicked() {
        guard let button = statusItem?.button else { return }
        let event = NSApp.currentEvent
        if StatusItemClick(type: event?.type, modifiers: event?.modifierFlags ?? []) == .showMenu {
            popover.performClose(nil)
            menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.maxY + 4), in: button)
        } else if popover.isShown {
            popover.performClose(nil)
        } else {
            showPopover()
        }
    }

    private func showPopover() {
        guard let button = statusItem?.button else { return }
        Performance.signposter.emitEvent("Show popover")
        starPrompt.popoverOpened()
        WindowPresentation.present(open: { [popover] in
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        })
    }

    private func updateLabel() {
        withObservationTracking {
            guard let button = statusItem?.button else { return }
            let interval = Performance.signposter.beginInterval("Menu bar label")
            defer { Performance.signposter.endInterval("Menu bar label", interval) }
            let display = settings.settings
            let showsReminder = updates.isShowingReminder
            button.title = menuBar.title(settings: display, updateAvailable: showsReminder)
            let newDayStart = settings.newDayStart
            button.image = menuBar.showsCalendarIcon ? NSImage(named: "MenuBarIcon")
                : menuBar.moonPhase(newDayStart: newDayStart).flatMap {
                    NSImage(systemSymbolName: $0.rawValue, accessibilityDescription: nil)
                }
            button.setAccessibilityTitle(
                menuBar.spokenTitle(settings: display, newDayStart: newDayStart, updateAvailable: showsReminder)
            )
        } onChange: { [weak self] in
            Task { @MainActor in self?.updateLabel() }
        }
    }
}
