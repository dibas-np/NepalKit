// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import SwiftUI

struct EventTimeSection: View {
    @Binding var draft: EventDraft
    @State private var originalZone: TimeZone

    init(draft: Binding<EventDraft>) {
        _draft = draft
        _originalZone = State(initialValue: draft.wrappedValue.timeZone)
    }

    var body: some View {
        Section {
            Toggle(Strings.allDay, isOn: $draft.isAllDay)
            if !draft.isAllDay {
                Group {
                    DatePicker(Strings.startsLabel, selection: clock($draft.startMinute), displayedComponents: .hourAndMinute)
                    DatePicker(Strings.endsLabel, selection: clock($draft.endMinute), displayedComponents: .hourAndMinute)
                }
                .environment(\.timeZone, .gmt)
                if draft.endsNextDay {
                    Text(Strings.endsNextDayLabel).font(.caption).foregroundStyle(.secondary)
                }
                if zones.count > 1 {
                    Picker(Strings.timeZoneLabel, selection: $draft.timeZone) {
                        ForEach(zones, id: \.self) { Text(Strings.timeZoneName($0)).tag($0) }
                    }
                } else {
                    LabeledContent(Strings.timeZoneLabel, value: Strings.timeZoneName(draft.timeZone))
                }
            }
        }
    }

    /// The event's own zone, Nepal and this Mac, without two that agree.
    private var zones: [TimeZone] {
        [TimeZone.nepal, .current].reduce(into: [originalZone]) { zones, zone in
            if !zones.contains(where: { $0.secondsFromGMT() == zone.secondsFromGMT() }) { zones.append(zone) }
        }
    }

    /// Minutes after midnight as a time on a day in GMT, which has no clock changes.
    private func clock(_ minute: Binding<Int>) -> Binding<Date> {
        Binding(
            get: { Date(timeIntervalSinceReferenceDate: Double(minute.wrappedValue) * 60) },
            set: { minute.wrappedValue = Int($0.timeIntervalSinceReferenceDate / 60) % EventDraft.dayMinutes }
        )
    }
}
