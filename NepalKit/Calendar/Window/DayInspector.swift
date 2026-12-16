// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import NepalKitStore
import SwiftData
import SwiftUI

struct DayInspector: View {
    let model: CalendarWindowModel
    let settings: DisplaySettings
    @State private var calendarMessage: String?

    var body: some View {
        if let day = model.selected {
            let detail = model.grid.detail(for: day, settings: settings)
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(detail.bikramSambat)
                            .font(.title2)
                            .bold()
                            .accessibilityLabel(detail.spokenBikramSambat)
                        Text(detail.gregorian)
                            .accessibilityLabel(detail.spokenGregorian)
                        if let relative = detail.relative {
                            Text(relative)
                                .foregroundStyle(.secondary)
                                .accessibilityLabel(detail.spokenRelative ?? relative)
                        }
                    }
                }
                if let facts = CalendarDayFacts(day.bikramSambat, settings: settings),
                   let spoken = CalendarDayFacts(day.bikramSambat, settings: DisplaySettings(digits: .latin, monthNames: settings.monthNames)) {
                    Section {
                        if let position = model.grid.dayOfYear(day.bikramSambat),
                           let left = model.grid.daysToNewYear(from: day.bikramSambat) {
                            LabeledContent(Strings.dayOfYearLabel, value: Strings.dayOfYear(position.day, of: position.of, digits: settings.digits))
                            LabeledContent(Strings.daysToNewYearLabel, value: settings.digits.format(left))
                        }
                    }
                    Section {
                        LabeledContent(Strings.tithiLabel, value: facts.tithi)
                        LabeledContent(Strings.nakshatraLabel, value: facts.nakshatra)
                        LabeledContent(Strings.sunriseLabel, value: facts.sunrise)
                            .accessibilityValue(spoken.sunrise)
                        LabeledContent(Strings.sunsetLabel, value: facts.sunset)
                            .accessibilityValue(spoken.sunset)
                    } header: {
                        Text(Strings.kathmanduSection)
                    } footer: {
                        Text(Strings.kathmanduFootnote)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                if !detail.festivals.isEmpty || !detail.holidays.isEmpty {
                    Section(Strings.observancesSection) {
                        ForEach(Array(zip(detail.festivals, detail.spokenFestivals)), id: \.0) { shown, spoken in
                            Text(shown).accessibilityLabel(spoken)
                        }
                        ForEach(detail.holidays, id: \.self) { holiday in
                            Text(holiday).foregroundStyle(.secondary)
                        }
                    }
                }
                if let personalEvents = model.personalEvents, !personalEvents.events(on: day.bikramSambat).isEmpty {
                    Section(Strings.yourEventsSection) {
                        ForEach(personalEvents.events(on: day.bikramSambat), id: \.persistentModelID) { event in
                            HStack {
                                Label {
                                    Text(event.title)
                                } icon: {
                                    Image(systemName: Symbols.calendarDot.rawValue)
                                        .foregroundStyle(ObservanceKind.personalEvent.color)
                                }
                                Spacer()
                                Button(Strings.deleteEventLabel, systemImage: Symbols.delete.rawValue) {
                                    personalEvents.delete(event)
                                }
                                .labelStyle(.iconOnly)
                                .buttonStyle(.borderless)
                            }
                        }
                    }
                }
                if let appleCalendar = model.appleCalendar, !appleCalendar.events(on: day.gregorian).isEmpty {
                    Section(Strings.dayEventsSection) {
                        ForEach(appleCalendar.events(on: day.gregorian)) { event in
                            LabeledContent {
                                Text(AppleCalendarModel.timeText(for: event, in: model.grid.timeZone))
                            } label: {
                                Label {
                                    Text(event.title)
                                } icon: {
                                    Image(systemName: Symbols.calendarDot.rawValue)
                                        .foregroundStyle(event.color)
                                }
                            }
                        }
                    }
                }
                Section {
                    HStack {
                        Button(Strings.copyDateLabel) { model.grid.copy(detail) }
                            .accessibilityHint(Strings.copyDateHelp)
                        Button(Strings.addToCalendarLabel) {
                            let event = model.grid.calendarEvent(for: day, settings: settings)
                            Task {
                                guard let appleCalendar = model.appleCalendar else { return }
                                calendarMessage = AppleCalendarModel.message(for: await appleCalendar.add(event))
                            }
                        }
                        .accessibilityHint(Strings.addToCalendarHelp)
                    }
                    let card = DayShareCard(detail: detail, tithi: CalendarDayFacts(day.bikramSambat, settings: settings)?.tithi)
                    if let image = card.image() {
                        ShareLink(item: image, preview: SharePreview(detail.bikramSambat, image: image)) {
                            Label(Strings.shareDayLabel, systemImage: Symbols.share.rawValue)
                        }
                    }
                    if let calendarMessage {
                        Text(calendarMessage).foregroundStyle(.secondary)
                    }
                }
            }
            .formStyle(.grouped)
            .onChange(of: day) { calendarMessage = nil }
        } else {
            ContentUnavailableView(Strings.dayDetailsLabel, systemImage: Symbols.calendar.rawValue, description: Text(Strings.selectADay))
        }
    }
}
