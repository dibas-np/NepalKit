// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
import NepalKitCore
import SwiftUI

struct AppleEventSheet: View {
    @State var form: AppleEventForm
    let settings: DisplaySettings
    let save: (AppleEventForm) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Form {
            FormTextField(label: Strings.eventTitleLabel, text: $form.title)
            BikramSambatDatePicker(title: Strings.eventDateLabel, date: $form.date, settings: settings)
            if let gregorian = GregorianDate(form.date, in: AppData.dataset) {
                LabeledContent(Strings.gregorianLabel, value: gregorian.formatted(digits: settings.digits))
            }
            FormTextField(label: Strings.eventLocationLabel, text: $form.location)
            FormTextField(label: Strings.notesLabel, text: $form.notes, axis: .vertical)
                .lineLimit(3 ... 8)
        }
        .formStyle(.grouped)
        .frame(minWidth: 420)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(Strings.cancelLabel) { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(Strings.saveLabel) {
                    save(form)
                    dismiss()
                }
                .disabled(form.trimmedTitle.isEmpty)
            }
        }
    }
}
