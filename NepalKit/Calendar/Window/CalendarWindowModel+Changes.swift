// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import Foundation
import NepalKitCore
import NepalKitStore

extension CalendarWindowModel {
    /// Opens the new event sheet for a day picked elsewhere in the app.
    func startEvent(on date: BikramSambatDate, title: String = "") {
        guard !isShowingSheet else { return }
        open(date)
        var draft = EventDraft(date: date, title: title)
        draft.addsToAppleCalendar = appleCalendar.map { [.fullAccess, .notDetermined].contains($0.access) } ?? false
        draft.timeZone = grid.timeZone
        startedEvent = draft
        showsNewEventSheet = true
    }

    func startEvent() {
        if !isShowingSheet { showsNewEventSheet = true }
    }

    /// A sheet that is already open may be half filled in.
    private var isShowingSheet: Bool {
        showsNewEventSheet || itemToEdit != nil || paper?.isShowing == true
    }

    func canChange(_ item: CalendarItem) -> Bool {
        switch item {
        case .personal: personalEvents != nil
        case let .apple(event): appleCalendar?.canChange(event) == true
        case .festival, .publicHoliday: false
        }
    }

    func deleteSelectedEvent() {
        if let selectedItem { askToDelete(selectedItem) }
    }

    func askToDelete(_ item: CalendarItem) {
        guard canChange(item) else { return }
        if case let .personal(event) = item, event.repeats == .never { delete(item) } else { itemToConfirmDeleting = item }
    }

    func delete(_ item: CalendarItem) {
        switch item {
        case let .personal(event): personalEvents?.delete(event)
        case let .apple(event): changeFailed = appleCalendar?.remove(event) != true
        case .festival, .publicHoliday: return
        }
        clear(item)
        itemToConfirmDeleting = nil
    }

    func change(_ event: PersonalEvent, to draft: EventDraft) {
        personalEvents?.change(event, to: draft)
        if draft.repeats == .never { go(to: draft.date) }
    }

    func firstDay(of event: AppleCalendarEvent) -> BikramSambatDate? {
        appleCalendar?.firstDay(of: event, in: grid.timeZone).flatMap { BikramSambatDate($0, in: grid.dataset) }
    }

    func change(_ event: AppleCalendarEvent, to form: AppleEventForm) {
        guard let from = appleCalendar?.firstDay(of: event, in: grid.timeZone)?.noonUTC,
              let to = GregorianDate(form.date, in: grid.dataset)?.noonUTC
        else { return }
        let days = Int((to.timeIntervalSince(from) / 86_400).rounded())
        changeFailed = appleCalendar?.change(event, to: AppleEventEdit(
            title: form.trimmedTitle, location: form.location, notes: form.notes, daysMoved: days
        )) != true
        clear(.apple(event))
        if !changeFailed { go(to: form.date) }
    }
}
