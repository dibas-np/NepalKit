// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import NepalKitTools
import SwiftUI

/// The popover's converter: type a date in either calendar and read it in both,
/// with how far it is from today and what falls on it.
struct PopoverConverter: View {
    let model: ConverterModel
    let settings: DisplaySettings
    var appleCalendar: AppleCalendarModel?
    /// Tools for today in the zone the person follows.
    let tools: () -> CalendarTools?

    @State private var text = ""
    @State private var isUnreadable = false
    @State private var calendarMessage: String?

    var body: some View {
        let facts = tools().flatMap { model.facts(tools: $0) }
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                TextField(Strings.typeAnyDateLabel, text: $text, prompt: Text(Strings.typeAnyDatePrompt))
                    .textFieldStyle(.roundedBorder)
                    .onChange(of: text) { read() }
                if isUnreadable {
                    Text(Strings.unreadableDate).font(.caption).foregroundStyle(.secondary)
                }
            }

            if let pair = model.pair {
                ConvertedCard(model: model, pair: pair, facts: facts, settings: settings, swap: swap)
                ConvertedChips(model: model, facts: facts, settings: settings)
                GlassEffectContainer(spacing: 8) {
                    HStack(spacing: 8) {
                        Button { add() } label: { Text(Strings.addToCalendarLabel).frame(maxWidth: .infinity) }
                            .buttonStyle(.glassProminent)
                            .disabled(appleCalendar == nil)
                            .help(Strings.addToCalendarHelp)
                        Button { model.copy(nepali: settings.digits == .devanagari) } label: {
                            Text(Strings.copyBothLabel).frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.glass)
                    }
                    .controlSize(.large)
                }
                if let calendarMessage {
                    Text(calendarMessage).font(.callout).foregroundStyle(.secondary)
                }
            } else {
                Text(Strings.converterOutOfRange).foregroundStyle(.secondary)
            }
        }
        .onChange(of: model.pair?.bikramSambat) { calendarMessage = nil }
    }

    private func read() {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let tools = tools() else {
            isUnreadable = false
            return
        }
        isUnreadable = !model.take(trimmed, tools: tools)
    }

    private func swap() {
        model.toggleDirection()
        if !text.isEmpty, let typed = model.typedInput { text = typed }
    }

    private func add() {
        guard let event = model.calendarEvent(settings: settings), let appleCalendar else { return }
        Task { calendarMessage = AppleCalendarModel.message(for: await appleCalendar.add(event)) }
    }
}

/// The input date over its conversion, with the swap between them.
private struct ConvertedCard: View {
    let model: ConverterModel
    let pair: (bikramSambat: BikramSambatDate, gregorian: GregorianDate)
    let facts: DayFacts?
    let settings: DisplaySettings
    let swap: () -> Void

    private var weekday: String? {
        guard let facts else { return nil }
        return settings.monthNames == .nepali ? facts.weekdayNepali : facts.weekday
    }

    var body: some View {
        let bikramSambat = Side(label: Strings.bikramSambatLabel, date: pair.bikramSambat.formatted(settings),
                                spoken: SpokenDate.bikramSambat(pair.bikramSambat, monthNames: settings.monthNames))
        let gregorian = Side(label: Strings.gregorianLabel, date: pair.gregorian.formatted(digits: settings.digits),
                             spoken: SpokenDate.gregorian(pair.gregorian))
        let (top, bottom) = model.direction == .bsToAD ? (bikramSambat, gregorian) : (gregorian, bikramSambat)
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(top.label)
                Spacer()
                if let weekday { Text(weekday) }
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
            DateLine(side: top, font: .title.bold())

            HStack(spacing: 10) {
                VStack { Divider() }
                Button(Strings.swapDirectionLabel, systemImage: "arrow.up.arrow.down", action: swap)
                    .labelStyle(.iconOnly)
                    .buttonStyle(.glass)
                    .buttonBorderShape(.circle)
                VStack { Divider() }
            }

            Text(bottom.label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            DateLine(side: bottom, font: .title2.bold())
            if facts?.isProvisional == true {
                Text(Strings.converterProvisionalNote).font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .background(Color(nsColor: .quaternarySystemFill), in: .rect(cornerRadius: 18))
    }

    struct Side {
        let label: String
        let date: String
        let spoken: String
    }

    private struct DateLine: View {
        let side: Side
        let font: Font

        var body: some View {
            Text(side.date)
                .font(font)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .textSelection(.enabled)
                .accessibilityLabel("\(side.label): \(side.spoken)")
        }
    }
}

/// How far from today, what falls on the day, and its week.
private struct ConvertedChips: View {
    let model: ConverterModel
    let facts: DayFacts?
    let settings: DisplaySettings

    var body: some View {
        let chips = [facts?.daysFromToday.map { Strings.relativeDays($0, digits: settings.digits) }]
            + (facts?.observances ?? []).map { settings.monthNames == .nepali ? $0.nepali : $0.english }
            + [model.isoWeek.map { Strings.weekNumber($0, digits: settings.digits) }]
        HStack(spacing: 6) {
            ForEach(chips.compactMap(\.self), id: \.self) { chip in
                Text(chip)
                    .font(.caption)
                    .lineLimit(1)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color(nsColor: .quaternarySystemFill), in: .capsule)
            }
        }
    }
}
