// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import SwiftUI

/// An item on the calendar, clicked the way Calendar's events are: a click
/// selects it, a double-click shows it in full.
struct CalendarItemView<Content: View>: View {
    let model: CalendarWindowModel
    let day: MonthGridDay
    let item: CalendarItem
    let settings: DisplaySettings
    @ViewBuilder let content: (_ isSelected: Bool) -> Content
    @State private var showsDetail = false

    var body: some View {
        let isSelected = model.selectedItem == item
        content(isSelected)
            .contentShape(.rect)
            // A double-click opens the details, as in Calendar, which needs the
            // tap count; the single click selects at once.
            .onTapGesture(count: 2) { open() }
            .simultaneousGesture(TapGesture().onEnded { model.select(item, on: day) })
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
            .accessibilityAction { open() }
            .accessibilityHint(Strings.eventDetailsHint)
            .popover(isPresented: $showsDetail, arrowEdge: .trailing) {
                CalendarItemPopover(
                    detail: model.detail(for: item, on: day, settings: settings),
                    delete: model.canDelete(item) ? { showsDetail = false; model.deleteSelectedEvent() } : nil,
                    showsInAppleCalendar: model.appleCalendarSwitch(for: item)
                )
            }
    }

    private func open() {
        model.select(item, on: day)
        showsDetail = true
    }
}

/// An item's details, in the popover a double-click opens.
/// An item's details, laid out as Calendar's own event popover: what and when,
/// where, the video call, who, which calendar, then the notes.
struct CalendarItemPopover: View {
    let detail: CalendarItemDetail
    var delete: (() -> Void)?
    /// For the person's own events: whether its dates show in the NepalKit calendar.
    var showsInAppleCalendar: Binding<Bool>?

    static let width: CGFloat = 320
    static let maxHeight: CGFloat = 560

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                EventHeading(detail: detail)
                if let location = detail.location {
                    EventSection {
                        Label(location, systemImage: Symbols.location.rawValue)
                            .textSelection(.enabled)
                    }
                }
                if let call = detail.call { EventCall(call: call) }
                if !detail.people.isEmpty { EventPeople(people: detail.people) }
                if let calendar = detail.calendar {
                    EventSection {
                        Label {
                            Text(calendar)
                        } icon: {
                            Image(systemName: Symbols.calendarDot.rawValue).foregroundStyle(detail.kind.color)
                        }
                        .accessibilityLabel("\(Strings.calendarLabel): \(calendar)")
                    }
                }
                if !detail.facts.isEmpty { EventFacts(facts: detail.facts) }
                if let notes = detail.notes {
                    EventSection {
                        Text(EventNotes.linked(notes))
                            .textSelection(.enabled)
                            .accessibilityLabel("\(Strings.notesLabel): \(notes)")
                    }
                }
                if let showsInAppleCalendar {
                    EventSection {
                        Toggle(Strings.addToAppleCalendarLabel, isOn: showsInAppleCalendar)
                            .help(Strings.showInAppleCalendarHelp)
                    }
                }
                if let delete {
                    Button(Strings.deleteEventLabel, systemImage: Symbols.delete.rawValue, role: .destructive, action: delete)
                        .buttonStyle(.glass)
                }
            }
            .padding(12)
            .frame(width: Self.width, alignment: .leading)
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(maxHeight: Self.maxHeight)
    }
}

/// The calendar's colour beside the title, the date, and the time, repeat and alerts.
private struct EventHeading: View {
    let detail: CalendarItemDetail

    var body: some View {
        EventSection {
            HStack(alignment: .top, spacing: 10) {
                Capsule()
                .fill(detail.kind.color)
                .frame(width: 4)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(detail.title)
                    .font(.title3.bold())
                    .textSelection(.enabled)
                    .accessibilityAddTraits(.isHeader)
                Text(detail.date)
                    .foregroundStyle(.secondary)
                ForEach(detail.schedule, id: \.self) { line in
                    Text(line)
                }
            }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// The video call's service, and a button that opens it.
private struct EventCall: View {
    let call: URL
    @Environment(\.openURL) private var openURL

    var body: some View {
        EventSection {
            HStack {
                Label(call.host() ?? call.absoluteString, systemImage: Symbols.videoCall.rawValue)
                    .lineLimit(1)
                Spacer()
                Button(Strings.joinCallLabel) { openURL(call) }
                    .buttonStyle(.glassProminent)
            }
        }
    }
}

/// Who's invited, with how each replied.
private struct EventPeople: View {
    let people: [EventAttendee]

    var body: some View {
        EventSection {
            VStack(alignment: .leading, spacing: 6) {
                ForEach(people, id: \.self) { person in
                Label {
                    Text(person.name).lineLimit(1).truncationMode(.middle)
                } icon: {
                    Image(systemName: symbol(person.response).rawValue)
                        .foregroundStyle(color(person.response))
                }
                .accessibilityElement(children: .combine)
                .accessibilityValue(Strings.response(person.response))
                .help(Strings.response(person.response))
            }
            }
            .accessibilityLabel(Strings.peopleLabel)
        }
    }

    private func symbol(_ response: EventAttendee.Response) -> Symbols {
        switch response {
        case .accepted: Symbols.accepted
        case .declined: Symbols.declined
        case .tentative, .pending: Symbols.noReply
        }
    }

    private func color(_ response: EventAttendee.Response) -> Color {
        switch response {
        case .accepted: .green
        case .declined: .red
        case .tentative, .pending: .secondary
        }
    }
}

private struct EventFacts: View {
    let facts: [CalendarItemDetail.Fact]

    var body: some View {
        EventSection {
            Grid(alignment: .leadingFirstTextBaseline, verticalSpacing: 4) {
            ForEach(facts, id: \.self) { fact in
                GridRow {
                    Text(fact.label)
                        .foregroundStyle(.secondary)
                        .gridColumnAlignment(.trailing)
                    Text(fact.value)
                        .textSelection(.enabled)
                }
            }
            }
        }
    }
}

/// One of the popover's grouped boxes, as Calendar draws them.
private struct EventSection<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(nsColor: .quaternarySystemFill), in: .rect(cornerRadius: 10))
    }
}

#if DEBUG
#Preview("Event details") {
    CalendarItemPopover(
        detail: CalendarItemDetail(
            title: "Hajurba's birthday", kind: .personalEvent, date: "Sunday, 5 Poush 2083 · 20 December 2026",
            facts: [
                .init(label: Strings.repeatLabel, value: "Every year on the same tithi"),
                .init(label: Strings.alertLabel, value: Strings.alertDayBefore),
                .init(label: Strings.appleWatchLabel, value: Strings.shownValue),
            ]
        ),
        delete: {}
    )
}
#endif
