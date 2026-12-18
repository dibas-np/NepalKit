// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import SwiftUI

/// Ask NepalKit in the popover: a question, and its answer as it's typed.
struct AskSection: View {
    let ask: AskModel
    let settings: DisplaySettings
    let show: (BikramSambatDate) -> Void
    @State private var question: String

    /// The popover stays short; the calendar's search shows every answer.
    static let rowLimit = 3

    init(ask: AskModel, settings: DisplaySettings, show: @escaping (BikramSambatDate) -> Void, question: String = "") {
        self.ask = ask
        self.settings = settings
        self.show = show
        _question = State(initialValue: question)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            TextField(Strings.askLabel, text: $question, prompt: Text(Strings.askPrompt))
                .textFieldStyle(.plain)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .glassEffect(in: .capsule)
                .onSubmit { ask.submit(question) }
            // The popover sizes to its content, so text that wraps needs its full
            // height asked for, or it is cut to one line.
            if let note = ask.note(for: question, settings: settings) {
                Text(note)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else if ask.failed(question, settings: settings) {
                Text(Strings.askNoAnswer)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ForEach(ask.rows(for: question, settings: settings).prefix(Self.rowLimit)) { row in
                AskAnswerRow(row: row, show: show, copy: { ask.copy(row) })
            }
        }
    }
}

private struct AskAnswerRow: View {
    let row: CalendarSearchResult
    let show: (BikramSambatDate) -> Void
    let copy: () -> Void

    var body: some View {
        HStack {
            Button { show(row.date) } label: {
                VStack(alignment: .leading) {
                    Text(row.title)
                        .font(.headline)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(row.detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .help(Strings.showInCalendarLabel)
            Button(Strings.copyDateLabel, systemImage: Symbols.copy.rawValue, action: copy)
                .labelStyle(.iconOnly)
                .buttonStyle(.glass)
        }
        .padding(10)
        .glassEffect(in: .rect(cornerRadius: 14))
    }
}

#if DEBUG
#Preview("Ask") {
    AskSection(
        ask: AskModel(timeZone: { .nepal }, now: { AppData.previewInstant }),
        settings: DisplaySettings(digits: .latin, monthNames: .transliterated), show: { _ in }
    )
    .padding()
    .frame(width: PopoverView.popoverWidth)
}

#Preview("Ask, answered") {
    AskSection(
        ask: AskModel(timeZone: { .nepal }, now: { AppData.previewInstant }),
        settings: DisplaySettings(digits: .devanagari, monthNames: .nepali), show: { _ in }, question: "upcoming festivals"
    )
    .padding()
    .frame(width: PopoverView.popoverWidth)
}
#endif
