// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import NepalKitStore
import SwiftUI

/// The sheets and alerts for editing and deleting an event.
struct EventChanges: ViewModifier {
    @Bindable var model: CalendarWindowModel
    let settings: DisplaySettings

    func body(content: Content) -> some View {
        content
            .sheet(item: $model.itemToEdit) { item in
                switch item {
                case let .personal(event):
                    NewEventSheet(
                        draft: EventDraft(event), today: model.grid.today ?? event.date, settings: settings, isEditing: true,
                        add: { model.change(event, to: $0) }
                    )
                case let .apple(event):
                    if let date = model.firstDay(of: event) {
                        AppleEventSheet(
                            form: AppleEventForm(title: event.title, location: event.location ?? "", notes: event.notes ?? "", date: date),
                            settings: settings, save: { model.change(event, to: $0) }
                        )
                    }
                case .festival, .publicHoliday: EmptyView()
                }
            }
            .confirmationDialog(
                Strings.deleteRepeatingTitle(title(of: model.itemToConfirmDeleting)),
                isPresented: Binding(get: { model.itemToConfirmDeleting != nil }, set: { if !$0 { model.itemToConfirmDeleting = nil } }),
                presenting: model.itemToConfirmDeleting
            ) { item in
                Button(Strings.deleteEventLabel, role: .destructive) { model.delete(item) }
            } message: { item in
                if case .apple = item { Text(Strings.deleteAppleEventMessage) } else { Text(Strings.deleteRepeatingMessage) }
            }
            .alert(Strings.changeEventFailed, isPresented: $model.changeFailed) {}
    }

    private func title(of item: CalendarItem?) -> String {
        switch item {
        case let .personal(event): event.title
        case let .apple(event): event.title
        case .festival, .publicHoliday, nil: ""
        }
    }
}
