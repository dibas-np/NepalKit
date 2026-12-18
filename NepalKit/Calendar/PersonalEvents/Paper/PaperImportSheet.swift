// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import SwiftUI

/// Every date found on a picture, to keep, retitle or leave out, then add at once.
struct PaperImportSheet: View {
    @Bindable var model: PaperImportModel
    let settings: DisplaySettings
    let canAddToAppleCalendar: Bool
    let add: ([EventDraft]) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(Strings.paperTitle)
                .font(.title2)
                .bold()
            if model.isReading {
                ProgressView(Strings.paperReading)
                if model.isSlow {
                    Text(Strings.paperReadingSlowly)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } else if model.foundNothing {
                Text(Strings.paperFoundNothing)
                    .foregroundStyle(.secondary)
            } else {
                Form {
                    ForEach($model.candidates) { $candidate in
                        Toggle(isOn: $candidate.isIncluded) {
                            VStack(alignment: .leading) {
                                TextField(Strings.eventTitleLabel, text: $candidate.title)
                                Text("\(candidate.date.formatted(settings)) · \(candidate.line)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                        }
                    }
                    if canAddToAppleCalendar {
                        Toggle(Strings.addToAppleCalendarLabel, isOn: $model.addsToAppleCalendar)
                    }
                }
                .formStyle(.grouped)
            }
            HStack {
                Spacer()
                Button(Strings.cancelLabel, role: .cancel) { model.dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button(Strings.paperAdd(model.candidates.filter(\.isIncluded).count, digits: settings.digits)) {
                    add(model.chosenDrafts())
                    model.dismiss()
                }
                .buttonStyle(.glassProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(!model.candidates.contains(where: \.isIncluded))
            }
        }
        .padding()
        .frame(minWidth: 420, minHeight: 240)
    }
}

#if DEBUG
#Preview("Dates from a picture") {
    let paper = PaperImportModel(reader: VisionPaperReader(), timeZone: { .nepal }, now: { AppData.previewInstant })
    paper.candidates = [
        PaperCandidate(title: "शुभ विवाह", date: BikramSambatDate(year: 2083, month: 10, day: 15), line: "२०८३ साल माघ १५ गते"),
        PaperCandidate(title: "Mehendi", date: BikramSambatDate(year: 2083, month: 10, day: 13), line: "Mehendi: 13 Magh 2083"),
    ]
    return PaperImportSheet(
        model: paper, settings: DisplaySettings(digits: .latin, monthNames: .transliterated), canAddToAppleCalendar: true, add: { _ in }
    )
}
#endif
