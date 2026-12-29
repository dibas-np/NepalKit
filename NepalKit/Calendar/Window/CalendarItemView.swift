// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import SwiftUI

struct CalendarItemView<Content: View>: View {
    let model: CalendarWindowModel
    let day: MonthGridDay
    let item: CalendarItem
    let settings: DisplaySettings
    @ViewBuilder let content: (_ isSelected: Bool) -> Content

    var body: some View {
        let isSelected = model.selectedItem == item
        content(isSelected)
            .contentShape(.rect)
            .onTapGesture(count: 2) { model.showDetails(of: item, on: day) }
            .simultaneousGesture(TapGesture().onEnded { model.select(item, on: day) })
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
            .accessibilityAction { model.showDetails(of: item, on: day) }
            .accessibilityHint(Strings.eventDetailsHint)
            .popover(isPresented: showsDetails, arrowEdge: .trailing) {
                let canChange = model.canChange(item)
                CalendarItemPopover(
                    detail: model.detail(for: item, on: day, settings: settings),
                    edit: canChange ? { model.hideDetails(); model.itemToEdit = item } : nil,
                    delete: canChange ? { model.hideDetails(); model.askToDelete(item) } : nil,
                    showsInAppleCalendar: model.appleCalendarSwitch(for: item),
                    showsOnWatch: model.watchSwitch(for: item)
                )
            }
    }

    private var showsDetails: Binding<Bool> {
        Binding(
            get: { model.showsDetails(of: item, on: day) },
            set: { if !$0, model.showsDetails(of: item, on: day) { model.hideDetails() } }
        )
    }
}

struct CalendarItemPopover: View {
    let detail: CalendarItemDetail
    var edit: (() -> Void)?
    var delete: (() -> Void)?
    var showsInAppleCalendar: Binding<Bool>?
    var showsOnWatch: Binding<Bool>?

    static let width: CGFloat = 320
    static let maxHeight: CGFloat = 560

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                EventHeading(detail: detail)
                if let location = detail.location {
                    EventSection {
                        Label {
                            Text(EventNotes.linked(location))
                        } icon: {
                            Image(systemName: Symbols.location.rawValue)
                        }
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
                if showsInAppleCalendar != nil || showsOnWatch != nil {
                    EventSection {
                        VStack(alignment: .leading) {
                            if let showsInAppleCalendar {
                                Toggle(Strings.addToAppleCalendarLabel, isOn: showsInAppleCalendar)
                                    .help(Strings.showInAppleCalendarHelp)
                            }
                            if let showsOnWatch {
                                Toggle(Strings.showOnWatchLabel, isOn: showsOnWatch)
                                    .help(Strings.showOnWatchHelp)
                            }
                        }
                    }
                }
                HStack {
                    if let edit {
                        Button(Strings.editEventLabel, systemImage: Symbols.edit.rawValue, action: edit)
                    }
                    if let delete {
                        Button(Strings.deleteEventLabel, systemImage: Symbols.delete.rawValue, role: .destructive, action: delete)
                    }
                }
                .buttonStyle(.glass)
            }
            .padding(12)
            .frame(width: Self.width, alignment: .leading)
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(maxHeight: Self.maxHeight)
    }
}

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
            ]
        ),
        edit: {},
        delete: {},
        showsInAppleCalendar: .constant(false),
        showsOnWatch: .constant(true)
    )
}
#endif
